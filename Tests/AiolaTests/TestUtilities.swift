import XCTest
@testable import Aiola

struct TestConstants {
    static let baseURL = "https://apis.test.com"
    static let authBaseURL = "https://auth.test.com"
    static let workflowID = "test-workflow-123"
    static let apiKey = "test-api-key-456"
    static let jwtToken = "test-jwt-token"
    static let sessionToken = "test-session-token"
}

struct TestJWTFactory {
    static func createValidJWTToken() -> String {
        let header = ["alg": "HS256", "typ": "JWT"]
        let currentTime = Date().timeIntervalSince1970
        let expirationTime = currentTime + 3600 // 1 hour from now
        let payload: [String: Any] = [
            "sub": "test-user",
            "iat": currentTime,
            "exp": expirationTime,
            "iss": "test-issuer"
        ]
        
        guard let headerData = try? JSONSerialization.data(withJSONObject: header),
              let payloadData = try? JSONSerialization.data(withJSONObject: payload) else {
            fatalError("Failed to serialize JWT data")
        }
        
        let headerBase64 = headerData.base64EncodedString()
        let payloadBase64 = payloadData.base64EncodedString()
        let signature = "dummy-signature-for-testing"
        
        return "\(headerBase64).\(payloadBase64).\(signature)"
    }
    
    static func createExpiredJWTToken() -> String {
        let header = ["alg": "HS256", "typ": "JWT"]
        let currentTime = Date().timeIntervalSince1970
        let expirationTime = currentTime - 3600 // 1 hour ago
        let payload: [String: Any] = [
            "sub": "test-user",
            "iat": currentTime - 7200, // issued 2 hours ago
            "exp": expirationTime,
            "iss": "test-issuer"
        ]
        
        guard let headerData = try? JSONSerialization.data(withJSONObject: header),
              let payloadData = try? JSONSerialization.data(withJSONObject: payload) else {
            fatalError("Failed to serialize JWT data")
        }
        
        let headerBase64 = headerData.base64EncodedString()
        let payloadBase64 = payloadData.base64EncodedString()
        let signature = "dummy-signature-for-testing"
        
        return "\(headerBase64).\(payloadBase64).\(signature)"
    }
}

class TestMockSetup {
    static func setupSuccessfulAuthMocks(mockHTTPClient: MockHTTPClient) {
        let tokenResponse = [
            "context": [
                "token": "temp-token-123"
            ]
        ]
        
        let sessionResponse = [
            "jwt": TestConstants.jwtToken,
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
    }
    
    static func setupSuccessfulTranscriptionMocks(mockHTTPClient: MockHTTPClient) {
        setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let transcriptionResponse = [
            "transcript": "Hello, this is a test transcription.",
            "raw_transcript": "Hello, this is a test transcription."
        ]
        
        mockHTTPClient.setMockUploadResponse(
            for: "\(TestConstants.baseURL)/api/speech-to-text/file",
            method: "POST",
            response: transcriptionResponse
        )
    }
    
    static func setupSuccessfulTTSMocks(mockHTTPClient: MockHTTPClient) {
        setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let ttsResponse: [String: Any] = [
            "audio_data": "mock audio data".data(using: .utf8)!
        ]
        
        mockHTTPClient.setMockResponse(
            for: "\(TestConstants.baseURL)/api/tts/synthesize",
            method: "POST",
            response: ttsResponse
        )
    }
}

class TestClientFactory {
    static func createSTTClient(httpClient: MockHTTPClient) -> STTClient {
        let options = AiolaClientOptions(
            apiKey: TestConstants.apiKey,
            baseURL: TestConstants.baseURL,
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID
        )
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: httpClient
        )
        return STTClient(options: options, authClient: authClient, httpClient: httpClient)
    }
    
    static func createTTSClient(httpClient: MockHTTPClient) -> TTSClient {
        let options = AiolaClientOptions(
            apiKey: TestConstants.apiKey,
            baseURL: TestConstants.baseURL,
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID
        )
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: httpClient
        )
        return TTSClient(options: options, authClient: authClient, httpClient: httpClient)
    }
    
    static func createAuthClient(httpClient: MockHTTPClient) -> AuthClient {
        return AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: httpClient
        )
    }
}