import XCTest
@testable import Aiola

final class STTClientTests: XCTestCase {
    
    func testTranscribeFileSuccess() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(
            fileData: audioData,
            fileName: "test.wav",
            language: "en",
            keywords: ["test": "keyword"]
        )
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        XCTAssertEqual(result.rawTranscript, "Hello, this is a test transcription.")
        
        XCTAssertEqual(mockHTTPClient.capturedUploads.count, 1)
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertEqual(upload.url, "\(TestConstants.baseURL)/api/speech-to-text/file")
        XCTAssertEqual(upload.method, "POST")
        XCTAssertEqual(upload.fileName, "test.wav")
        XCTAssertEqual(upload.mimeType, "audio/wav")
        XCTAssertEqual(upload.fileData, audioData)
        
        XCTAssertEqual(upload.headers["Authorization"], "Bearer \(TestConstants.jwtToken)")
        
        XCTAssertEqual(upload.formData["language"] as? String, "en")
        XCTAssertNotNil(upload.formData["keywords"])
    }
    
    func testTranscribeFileWithDefaultParameters() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertEqual(upload.fileName, "audio.wav")
        XCTAssertEqual(upload.formData["language"] as? String, "en")
        XCTAssertNil(upload.formData["keywords"])
    }
    
    func testTranscribeFileWithSessionToken() async throws {
        let mockHTTPClient = MockHTTPClient()
        let validSessionToken = TestJWTFactory.createValidJWTToken()
        let options = AiolaClientOptions(
            sessionToken: validSessionToken,
            baseURL: TestConstants.baseURL,
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID
        )
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: mockHTTPClient
        )
        let sttClient = STTClient(options: options, authClient: authClient, httpClient: mockHTTPClient)
        
        let transcriptionResponse = [
            "transcript": "Hello, this is a test transcription.",
            "raw_transcript": "Hello, this is a test transcription."
        ]
        
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: transcriptionResponse
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        // Verify no auth requests were made (session token was used directly)
        XCTAssertEqual(mockHTTPClient.capturedRequests.count, 0)
        
        // Verify session token was used in upload request
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertEqual(upload.headers["Authorization"], "Bearer \(validSessionToken)")
    }
    
    func testTranscribeFileWithInvalidResponse() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let invalidResponse = [
            "other_field": "value"
        ]
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: invalidResponse
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        do {
            _ = try await sttClient.transcribeFile(fileData: audioData)
            XCTFail("Should throw error for invalid response")
        } catch let error as AiolaError {
            if case .serverError(let message, _) = error {
                XCTAssertTrue(message.contains("Invalid transcription response format"))
            } else {
                XCTFail("Expected serverError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testTranscribeFileWithNetworkError() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        mockHTTPClient.setMockUploadError(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            error: AiolaError.connectionError("Network failure")
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        do {
            _ = try await sttClient.transcribeFile(fileData: audioData)
            XCTFail("Should throw error for network failure")
        } catch let error as AiolaError {
            if case .connectionError(let message) = error {
                XCTAssertEqual(message, "Network failure")
            } else {
                XCTFail("Expected connectionError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testTranscribeFileWithAuthenticationError() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        mockHTTPClient.setMockError(
            for: "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token",
            method: "POST",
            error: AiolaError.authenticationError("Unauthorized")
        )
        mockHTTPClient.setMockError(
            for: "\(TestConstants.authBaseURL)/voip-auth/session",
            method: "POST",
            error: AiolaError.authenticationError("Unauthorized")
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        do {
            _ = try await sttClient.transcribeFile(fileData: audioData)
            XCTFail("Should throw error for authentication failure")
        } catch let error as AiolaError {
            if case .authenticationError(let message) = error {
                XCTAssertEqual(message, "Unauthorized")
            } else {
                XCTFail("Expected authenticationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testTranscribeFileWithServerError() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        mockHTTPClient.setMockUploadError(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            error: AiolaError.serverError("Internal server error", 500)
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        do {
            _ = try await sttClient.transcribeFile(fileData: audioData)
            XCTFail("Should throw error for server error")
        } catch let error as AiolaError {
            if case .serverError(let message, let statusCode) = error {
                XCTAssertEqual(message, "Internal server error")
                XCTAssertEqual(statusCode, 500)
            } else {
                XCTFail("Expected serverError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testTranscribeFileWithEmptyFileData() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let emptyData = Data()
        
        do {
            _ = try await sttClient.transcribeFile(fileData: emptyData)
            XCTFail("Should throw error for empty file data")
        } catch let error as AiolaError {
            if case .fileError(let message) = error {
                XCTAssertTrue(message.contains("File data cannot be empty"))
            } else {
                XCTFail("Expected fileError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testTranscribeFileWithKeywords() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let audioData = "test audio data".data(using: .utf8)!
        let keywords = ["name": "John", "company": "Acme Corp"]
        
        let result = try await sttClient.transcribeFile(
            fileData: audioData,
            fileName: "test.wav",
            language: "en",
            keywords: keywords
        )
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertNotNil(upload.formData["keywords"])
        
        if let keywordsString = upload.formData["keywords"] as? String,
           let keywordsData = keywordsString.data(using: .utf8),
           let parsedKeywords = try? JSONSerialization.jsonObject(with: keywordsData) as? [String: String] {
            XCTAssertEqual(parsedKeywords, keywords)
        } else {
            XCTFail("Keywords should be properly serialized as JSON string")
        }
    }
    
    func testTranscribeFileWithDifferentLanguage() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(
            fileData: audioData,
            fileName: "test.wav",
            language: "es"
        )
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertEqual(upload.formData["language"] as? String, "es")
    }
    
    func testTranscribeFileWithNilKeywords() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(
            fileData: audioData,
            fileName: "test.wav",
            language: "en",
            keywords: nil
        )
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertNil(upload.formData["keywords"])
    }
    
    func testTranscribeFileWithEmptyKeywords() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let audioData = "test audio data".data(using: .utf8)!
        let emptyKeywords: [String: String] = [:]
        
        let result = try await sttClient.transcribeFile(
            fileData: audioData,
            fileName: "test.wav",
            language: "en",
            keywords: emptyKeywords
        )
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertNotNil(upload.formData["keywords"])
        
        if let keywordsString = upload.formData["keywords"] as? String {
            XCTAssertEqual(keywordsString, "{}")
        } else {
            XCTFail("Empty keywords should be serialized as '{}'")
        }
    }
    
    func testTranscribeFileAuthenticationFlow() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        XCTAssertEqual(mockHTTPClient.capturedRequests.count, 2)
        XCTAssertEqual(mockHTTPClient.capturedUploads.count, 1)
        
        // Verify first auth request (API key to temp token)
        let firstAuthRequest = mockHTTPClient.capturedRequests[0]
        XCTAssertEqual(firstAuthRequest.method, "POST")
        XCTAssertEqual(firstAuthRequest.url, "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token")
        
        // Verify second auth request (temp token to JWT)
        let secondAuthRequest = mockHTTPClient.capturedRequests[1]
        XCTAssertEqual(secondAuthRequest.method, "POST")
        XCTAssertEqual(secondAuthRequest.url, "\(TestConstants.authBaseURL)/voip-auth/session")
        
        // Verify upload request uses JWT token
        let uploadRequest = mockHTTPClient.capturedUploads[0]
        XCTAssertEqual(uploadRequest.headers["Authorization"], "Bearer \(TestConstants.jwtToken)")
    }
    
    func testTranscribeFileWithInvalidJWTToken() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        let tokenResponse = [
            "context": [
                "token": "temp-token-123"
            ]
        ]
        
        let invalidJWT = "invalid.jwt.token"
        let sessionResponse = [
            "jwt": invalidJWT,
            "sessionId": "session-456"
        ]
        
        mockHTTPClient.setMockResponse(
            for: "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token",
            method: "POST",
            response: tokenResponse
        )
        mockHTTPClient.setMockResponse(
            for: "\(TestConstants.authBaseURL)/voip-auth/session",
            method: "POST",
            response: sessionResponse
        )
        
        let transcriptionResponse = [
            "transcript": "Hello, this is a test transcription.",
            "raw_transcript": "Hello, this is a test transcription."
        ]
        
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: transcriptionResponse
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        // Verify response still works (invalid JWT is passed through)
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        // Verify invalid JWT was used in request
        let upload = mockHTTPClient.capturedUploads[0]
        XCTAssertEqual(upload.headers["Authorization"], "Bearer \(invalidJWT)")
    }
    
    func testTranscribeFileWithSegmentsAndMetadata() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let transcriptionResponse: [String: Any] = [
            "transcript": "Hello, this is a test transcription.",
            "raw_transcript": "Hello, this is a test transcription.",
            "segments": [
                ["start": 0.0, "end": 1.5],
                ["start": 1.5, "end": 3.0]
            ] as [[String: Any]],
            "metadata": [
                "file_duration": 3.0,
                "language": "en",
                "sample_rate": 16000,
                "num_channels": 1,
                "segments_count": 2,
                "total_speech_duration": 3.0
            ] as [String: Any]
        ]
        
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: transcriptionResponse
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        XCTAssertEqual(result.rawTranscript, "Hello, this is a test transcription.")
        
        XCTAssertEqual(result.segments.count, 2)
        XCTAssertEqual(result.segments[0].start, 0.0)
        XCTAssertEqual(result.segments[0].end, 1.5)
        XCTAssertEqual(result.segments[1].start, 1.5)
        XCTAssertEqual(result.segments[1].end, 3.0)
        
        XCTAssertEqual(result.metadata.fileDuration, 3.0)
        XCTAssertEqual(result.metadata.language, "en")
        XCTAssertEqual(result.metadata.sampleRate, 16000)
        XCTAssertEqual(result.metadata.numChannels, 1)
        XCTAssertEqual(result.metadata.segmentsCount, 2)
        XCTAssertEqual(result.metadata.totalSpeechDuration, 3.0)
    }

    func testTranscribeFileWithEmptySegments() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let transcriptionResponse: [String: Any] = [
            "transcript": "Hello, this is a test transcription.",
            "raw_transcript": "Hello, this is a test transcription.",
            "segments": [] as [[String: Any]],
            "metadata": [
                "file_duration": 3.0,
                "language": "en"
            ] as [String: Any]
        ]
        
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: transcriptionResponse
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        XCTAssertEqual(result.segments.count, 0)
        
        XCTAssertEqual(result.metadata.fileDuration, 3.0)
        XCTAssertEqual(result.metadata.language, "en")
        XCTAssertNil(result.metadata.sampleRate)
    }

    func testTranscribeFileWithMissingSegmentsAndMetadata() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let transcriptionResponse: [String: Any] = [
            "transcript": "Hello, this is a test transcription.",
            "raw_transcript": "Hello, this is a test transcription."
        ]
        
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: transcriptionResponse
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        XCTAssertEqual(result.segments.count, 0)
        XCTAssertNil(result.metadata.fileDuration)
        XCTAssertNil(result.metadata.language)
        XCTAssertNil(result.metadata.sampleRate)
    }

    func testTranscribeFileWithPartialMetadata() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let transcriptionResponse: [String: Any] = [
            "transcript": "Hello, this is a test transcription.",
            "raw_transcript": "Hello, this is a test transcription.",
            "metadata": [
                "file_duration": 5.2,
                "language": "es"
                // Missing: sample_rate, num_channels, etc.
            ] as [String: Any]
        ]
        
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: transcriptionResponse
        )
        
        let audioData = "test audio data".data(using: .utf8)!
        
        let result = try await sttClient.transcribeFile(fileData: audioData)
        
        XCTAssertEqual(result.transcript, "Hello, this is a test transcription.")
        
        XCTAssertEqual(result.metadata.fileDuration, 5.2)
        XCTAssertEqual(result.metadata.language, "es")
        
        XCTAssertNil(result.metadata.sampleRate)
        XCTAssertNil(result.metadata.numChannels)
        XCTAssertNil(result.metadata.segmentsCount)
    }
    
    func testTranscribeFileWithVadConfig() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        let vadConfig = VadConfig(
            threshold: 0.5,
            minSpeechMs: 100.0,
            minSilenceMs: 200.0,
            maxSegmentMs: 5000.0
        )
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let response = try await sttClient.transcribeFile(
            fileData: "test audio data".data(using: .utf8)!,
            fileName: "test.wav",
            language: "en",
            keywords: ["test": "value"],
            vadConfig: vadConfig
        )
        
        let uploadCall = mockHTTPClient.capturedUploads.first!
        let formData = uploadCall.formData
        
        XCTAssertEqual(formData["language"] as? String, "en")
        XCTAssertEqual(formData["keywords"] as? String, "{\"test\":\"value\"}")
        
        let vadConfigJSON = formData["vad_config"] as? String
        XCTAssertNotNil(vadConfigJSON)
        
        let vadConfigData = vadConfigJSON!.data(using: .utf8)!
        let vadConfigDict = try JSONSerialization.jsonObject(with: vadConfigData) as! [String: Any]
        
        XCTAssertEqual(vadConfigDict["threshold"] as? Double, 0.5)
        XCTAssertEqual(vadConfigDict["min_speech_ms"] as? Double, 100.0)
        XCTAssertEqual(vadConfigDict["min_silence_ms"] as? Double, 200.0)
        XCTAssertEqual(vadConfigDict["max_segment_ms"] as? Double, 5000.0)
        
        XCTAssertEqual(response.transcript, "Hello, this is a test transcription.")
        XCTAssertEqual(response.rawTranscript, "Hello, this is a test transcription.")
    }
    
    func testTranscribeFileWithVadConfigNilValues() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        let vadConfig = VadConfig(
            threshold: 0.3,
            minSpeechMs: nil,
            minSilenceMs: 300.0,
            maxSegmentMs: nil
        )
        
        TestMockSetup.setupSuccessfulTranscriptionMocks(mockHTTPClient: mockHTTPClient)
        
        let response = try await sttClient.transcribeFile(
            fileData: "test audio data".data(using: .utf8)!,
            vadConfig: vadConfig
        )
        
        let uploadCall = mockHTTPClient.capturedUploads.first!
        let formData = uploadCall.formData
        
        let vadConfigJSON = formData["vad_config"] as? String
        XCTAssertNotNil(vadConfigJSON)
        
        let vadConfigData = vadConfigJSON!.data(using: .utf8)!
        let vadConfigDict = try JSONSerialization.jsonObject(with: vadConfigData) as! [String: Any]
        
        XCTAssertEqual(vadConfigDict["threshold"] as? Double, 0.3)
        XCTAssertEqual(vadConfigDict["min_silence_ms"] as? Double, 300.0)
        
        // Check that nil values are properly represented as NSNull in JSON
        XCTAssertTrue(vadConfigDict["min_speech_ms"] is NSNull, "min_speech_ms should be NSNull")
        XCTAssertTrue(vadConfigDict["max_segment_ms"] is NSNull, "max_segment_ms should be NSNull")
        
        XCTAssertEqual(response.transcript, "Hello, this is a test transcription.")
    }
    
    func testStreamWithVadConfig() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        let vadConfig = VadConfig(
            threshold: 0.3,
            minSpeechMs: 150.0,
            minSilenceMs: 300.0,
            maxSegmentMs: 10000.0
        )
        
        let streamConfig = StreamConfig(
            language: "es",
            keywords: ["spanish": "test"],
            vadConfig: vadConfig
        )
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let connection = try await sttClient.stream(config: streamConfig)
        
        XCTAssertNotNil(connection)
        XCTAssertFalse(connection.isConnected) // Not connected yet
    }
    
    func testStreamWithTasksConfig() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        let translation = TranslationPayload(
            srcLangCode: "en",
            dstLangCode: "es"
        )
        let tasksConfig = TasksConfig(translation: translation)
        
        let streamConfig = StreamConfig(
            language: "en",
            tasksConfig: tasksConfig
        )
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let connection = try await sttClient.stream(config: streamConfig)
        
        XCTAssertNotNil(connection)
        XCTAssertFalse(connection.isConnected) // Not connected yet
    }
    
    func testStreamWithTasksConfigNilTranslation() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        let tasksConfig = TasksConfig(translation: nil)
        
        let streamConfig = StreamConfig(
            language: "en",
            tasksConfig: tasksConfig
        )
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let connection = try await sttClient.stream(config: streamConfig)
        
        XCTAssertNotNil(connection)
        XCTAssertFalse(connection.isConnected) // Not connected yet
    }
    
    func testStreamWithVadConfigAndTasksConfig() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        let vadConfig = VadConfig(
            threshold: 0.5,
            minSpeechMs: 100.0,
            minSilenceMs: 200.0,
            maxSegmentMs: 5000.0
        )
        
        let translation = TranslationPayload(
            srcLangCode: "en",
            dstLangCode: "fr"
        )
        let tasksConfig = TasksConfig(translation: translation)
        
        let streamConfig = StreamConfig(
            language: "en",
            keywords: ["test": "value"],
            vadConfig: vadConfig,
            tasksConfig: tasksConfig
        )
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let connection = try await sttClient.stream(config: streamConfig)
        
        XCTAssertNotNil(connection)
        XCTAssertFalse(connection.isConnected) // Not connected yet
    }
    
    func testSetKeywords() async throws {
        let mockHTTPClient = MockHTTPClient()
        let sttClient = TestClientFactory.createSTTClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let connection = try await sttClient.stream(config: StreamConfig(language: "en"))
        
        let keywords = ["test": "value", "another": "keyword"]
        connection.setKeywords(keywords)
        
        // Then: Should not crash (we can't easily test socket emission in unit tests)
        // The actual socket emission is tested in integration tests
        XCTAssertNotNil(connection)
    }
}