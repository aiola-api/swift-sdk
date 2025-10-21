import XCTest
@testable import Aiola

final class TTSClientIntegrationTests: XCTestCase {
    
    private func createTTSClient(sessionToken: String) -> TTSClient {
        let httpClient = HTTPClient()
        let options = AiolaClientOptions(
            sessionToken: sessionToken,
            baseURL: IntegrationTestConfig.devBaseURL,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        let authClient = AuthClient(
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID,
            httpClient: httpClient
        )
        return TTSClient(options: options, authClient: authClient, httpClient: httpClient)
    }
    
    private func validateAudioData(_ audioData: Data) {
        XCTAssertFalse(audioData.isEmpty, "Audio data should not be empty")
        XCTAssertGreaterThan(audioData.count, 1000, "Audio data should be substantial (at least 1KB)")
    }
    
    func testRealAPISynthesize() async throws {
        let httpClient = HTTPClient()
        
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let ttsClient = createTTSClient(sessionToken: sessionResponse.sessionToken)
        
        let audioData = try await ttsClient.synthesize(
            text: "Hola, como estas? bien y tu?",
            voice: "tara",
            language: "en"
        )
        
        validateAudioData(audioData)
        
        let firstBytes = audioData.prefix(3)
        let isMP3 = firstBytes == Data([0xFF, 0xFB, 0x90]) || firstBytes == Data([0x49, 0x44, 0x33])
        XCTAssertTrue(isMP3 || audioData.count > 500, "Audio data should be valid audio format")
        
        // Save audio to file
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFileName = "tts_test_audio.mp3"
        let audioFileURL = documentsPath.appendingPathComponent(audioFileName)
        
        do {
            try audioData.write(to: audioFileURL)
            print("💾 Audio saved to: \(audioFileURL.path)")
        } catch {
            XCTFail("Failed to save audio file: \(error)")
        }
    }
    
    func testRealAPISynthesizeWithDefaultLanguage() async throws {
        let httpClient = HTTPClient()
        
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let ttsClient = createTTSClient(sessionToken: sessionResponse.sessionToken)
        
        let audioData = try await ttsClient.synthesize(
            text: "Hello, this is a test without specifying language.",
            voice: "zoe"
        )
        
        validateAudioData(audioData)
    }

    func testRealAPIStream() async throws {
        let httpClient = HTTPClient()
        
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let ttsClient = createTTSClient(sessionToken: sessionResponse.sessionToken)
        
        let audioChunks = try await ttsClient.stream(
            text: "Hello, this is a test of the TTS streaming functionality.",
            voice: "tara",
            language: "en"
        )
        
        var totalBytes = 0
        for (index, chunk) in audioChunks.enumerated() {
            totalBytes += chunk.count
        }
        
        XCTAssertFalse(audioChunks.isEmpty, "Should receive at least one audio chunk")
        XCTAssertGreaterThan(totalBytes, 1000, "Audio data should be substantial (at least 1KB)")
        
        let fullAudio = audioChunks.reduce(Data(), +)
        XCTAssertEqual(fullAudio.count, totalBytes, "Concatenated audio should match total bytes")
    }
}