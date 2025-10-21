import Foundation

public class STTClient {
    
    private let options: AiolaClientOptions
    private let authClient: AuthClient
    private let httpClient: HTTPClientProtocol
    
    internal init(
        options: AiolaClientOptions,
        authClient: AuthClient,
        httpClient: HTTPClientProtocol
    ) {
        self.options = options
        self.authClient = authClient
        self.httpClient = httpClient
    }
    
    public func transcribeFile(
        fileData: Data,
        fileName: String = "audio.wav",
        language: String? = nil,
        keywords: [String: String]? = nil,
        vadConfig: VadConfig? = nil
    ) async throws -> TranscriptionResponse {
        
        AiolaLogger.info("Starting file transcription for: \(fileName)")
        
        guard !fileData.isEmpty else {
            AiolaLogger.error("File data is empty")
            throw AiolaError.fileError("File data cannot be empty")
        }
        
        let token = try await authClient.getSessionToken(
            sessionToken: options.sessionToken,
            apiKey: options.apiKey
        )
        
        var formData: [String: Any] = [
            "language": language ?? "en"
        ]
        
        if let keywords = keywords {
            let keywordsJSON = try JSONSerialization.data(withJSONObject: keywords)
            if let keywordsString = String(data: keywordsJSON, encoding: .utf8) {
                formData["keywords"] = keywordsString
            }
        }
        
        if let vadConfig = vadConfig {
            let vadConfigDict: [String: Any] = [
                "threshold": vadConfig.threshold as Any,
                "min_speech_ms": vadConfig.minSpeechMs as Any,
                "min_silence_ms": vadConfig.minSilenceMs as Any,
                "max_segment_ms": vadConfig.maxSegmentMs as Any
            ]
            let vadConfigJSON = try JSONSerialization.data(withJSONObject: vadConfigDict)
            if let vadConfigString = String(data: vadConfigJSON, encoding: .utf8) {
                formData["vad_config"] = vadConfigString
            }
        }
        
        do {
            let response = try await httpClient.uploadMultipart(
                url: "\(options.baseURL)/api/speech-to-text/file",
                method: "POST",
                headers: [
                    "Authorization": "Bearer \(token)"
                ],
                formData: formData,
                fileData: fileData,
                fileName: fileName,
                mimeType: "audio/wav"
            )
            
            guard let transcript = response["transcript"] as? String,
                  let rawTranscript = response["raw_transcript"] as? String else {
                throw AiolaError.serverError("Invalid transcription response format", 400)
            }
            
            var segments: [Segment] = []
            if let segmentsData = response["segments"] as? [[String: Any]] {
                for segmentData in segmentsData {
                    if let start = segmentData["start"] as? Double,
                       let end = segmentData["end"] as? Double {
                        segments.append(Segment(start: start, end: end))
                    }
                }
            }
            
            var metadata = TranscriptionMetadata()
            if let metadataData = response["metadata"] as? [String: Any] {
                metadata = TranscriptionMetadata(
                    fileDuration: metadataData["file_duration"] as? Double,
                    language: metadataData["language"] as? String,
                    sampleRate: metadataData["sample_rate"] as? Int,
                    numChannels: metadataData["num_channels"] as? Int,
                    timestampUTC: metadataData["timestamp_utc"] as? String,
                    segmentsCount: metadataData["segments_count"] as? Int,
                    totalSpeechDuration: metadataData["total_speech_duration"] as? Double
                )
            }
            
            AiolaLogger.info("Transcription completed successfully")
            return TranscriptionResponse(
                transcript: transcript,
                rawTranscript: rawTranscript,
                segments: segments,
                metadata: metadata
            )
        } catch let urlError as URLError {
            throw AiolaError.connectionError("Network error during transcription: \(urlError.localizedDescription)")
        } catch let aiolaError as AiolaError {
            throw aiolaError
        } catch {
            throw AiolaError.serverError("Transcription failed: \(error.localizedDescription)", 0)
        }
    }

    
    public func stream(config: StreamConfig = StreamConfig()) async throws -> StreamConnection {
        let token = try await authClient.getSessionToken(
            sessionToken: options.sessionToken,
            apiKey: options.apiKey
        )
         
        let executionID = config.executionID ?? UUID().uuidString
        
        var queryParams: [String: String] = [
            "execution_id": executionID,
            "flow_id": config.workflowID ?? options.workflowID,
            "lang_code": config.language ?? "en",
            "time_zone": config.timeZone ?? "UTC",
            "x-aiola-api-token": token
        ]
        
        if let keywords = config.keywords {
            do {
                let keywordsJSON = try JSONSerialization.data(withJSONObject: keywords)
                if let keywordsString = String(data: keywordsJSON, encoding: .utf8) {
                    queryParams["keywords"] = keywordsString
                }
            } catch {
                // If keywords serialization fails, just skip them
            }
        }
        
        if let vadConfig = config.vadConfig {
            do {
                let vadConfigJSON = try JSONSerialization.data(withJSONObject: [
                    "threshold": vadConfig.threshold,
                    "min_speech_ms": vadConfig.minSpeechMs,
                    "min_silence_ms": vadConfig.minSilenceMs,
                    "max_segment_ms": vadConfig.maxSegmentMs
                ])
                if let vadConfigString = String(data: vadConfigJSON, encoding: .utf8) {
                    queryParams["vad_config"] = vadConfigString
                }
            } catch {
                // If vad_config serialization fails, just skip it
            }
        }
        
        if let tasksConfig = config.tasksConfig {
            do {
                var tasksConfigDict: [String: Any] = [:]
                
                if let translation = tasksConfig.translation {
                    tasksConfigDict["TRANSLATION"] = [
                        "src_lang_code": translation.srcLangCode,
                        "dst_lang_code": translation.dstLangCode
                    ]
                }
                
                let tasksConfigJSON = try JSONSerialization.data(withJSONObject: tasksConfigDict)
                if let tasksConfigString = String(data: tasksConfigJSON, encoding: .utf8) {
                    queryParams["tasks_config"] = tasksConfigString
                }
            } catch {
                // If tasks_config serialization fails, just skip it
            }
        }
        
        let streamingBaseURL = options.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        
        AiolaLogger.debug("Attempting to connect to streaming URL: \(streamingBaseURL)")
        AiolaLogger.debug("Query params: \(queryParams)")
        
        let headers: [String: String] = [
            "Authorization": "Bearer \(token)",
            "x-aiola-api-token": token
        ]
        
        return StreamConnection(
            config: config, 
            url: streamingBaseURL,
            headers: headers,
            socketioPath: "/api/voice-streaming/socket.io",
            namespace: "/events",
            connectionParams: queryParams
        )
    }
}
