import Foundation

public class TTSClient {
    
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
    
    private func buildTTSRequestBody(text: String, voice: String, language: String?) -> [String: Any] {
        var requestBody: [String: Any] = [
            "text": text,
            "voice": voice
        ]
        
        if let language = language {
            requestBody["language"] = language
        }
        
        return requestBody
    }
    
    public func synthesize(
        text: String,
        voice: String,
        language: String? = nil
    ) async throws -> Data {
        
        AiolaLogger.info("Starting TTS synthesis with voice: \(voice)")
        
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            AiolaLogger.error("TTS text is empty")
            throw AiolaError.validationError("Text cannot be empty")
        }
        
        let token = try await authClient.getSessionToken(
            sessionToken: options.sessionToken,
            apiKey: options.apiKey
        )
        
        let requestBody = buildTTSRequestBody(text: text, voice: voice, language: language)
        
        do {
            let audioData = try await httpClient.requestBinary(
                url: "\(options.baseURL)/api/tts/synthesize",
                method: "POST",
                headers: [
                    "Authorization": "Bearer \(token)",
                    "Accept": "audio/*",
                    "Content-Type": "application/json"
                ],
                body: requestBody
            )
            
            AiolaLogger.info("TTS synthesis completed successfully")
            return audioData
            
        } catch let urlError as URLError {
            throw AiolaError.connectionError("Network error during TTS synthesis: \(urlError.localizedDescription)")
        } catch let aiolaError as AiolaError {
            throw aiolaError
        } catch {
            throw AiolaError.serverError("TTS synthesis failed: \(error.localizedDescription)", 0)
        }
    }
    
    public func stream(
        text: String,
        voice: String,
        language: String? = nil
    ) async throws -> [Data] {
        
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AiolaError.validationError("Text cannot be empty")
        }
        
        let token = try await authClient.getSessionToken(
            sessionToken: options.sessionToken,
            apiKey: options.apiKey
        )
        
        let requestBody = buildTTSRequestBody(text: text, voice: voice, language: language)
        
        return try await httpClient.requestBinaryStream(
            url: "\(options.baseURL)/api/tts/stream",
            method: "POST",
            headers: [
                "Authorization": "Bearer \(token)",
                "Accept": "audio/*",
                "Content-Type": "application/json"
            ],
            body: requestBody
        )
    }
}
    