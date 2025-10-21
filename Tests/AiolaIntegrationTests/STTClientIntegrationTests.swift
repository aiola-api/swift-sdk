import XCTest
@testable import Aiola

final class STTClientIntegrationTests: XCTestCase {
    
    
    private func createSTTClient(sessionToken: String) -> STTClient {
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
        return STTClient(options: options, authClient: authClient, httpClient: httpClient)
    }
    
    private func loadSampleAudioData() throws -> Data {
        guard let audioURL = Bundle.module.url(forResource: "sample-audio", withExtension: "wav"),
              let audioData = try? Data(contentsOf: audioURL) else {
            throw TestError.sampleAudioNotFound
        }
        return audioData
    }
    
    private func loadFrenchAudioData() throws -> Data {
        guard let audioURL = Bundle.module.url(forResource: "French1", withExtension: "mp3"),
              let audioData = try? Data(contentsOf: audioURL) else {
            throw TestError.frenchAudioNotFound
        }
        return audioData
    }
    
    
    private func validateTranscriptionResponse(_ response: TranscriptionResponse) {
        XCTAssertFalse(response.transcript.isEmpty, "Transcript should not be empty")
        XCTAssertFalse(response.rawTranscript.isEmpty, "Raw transcript should not be empty")
    }
    
    enum TestError: Error {
        case sampleAudioNotFound
        case frenchAudioNotFound
    }
    
    func testRealAPITranscribeFile() async throws {
        let httpClient = HTTPClient()
        
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let sttClient = createSTTClient(sessionToken: sessionResponse.sessionToken)
        
        let audioData = try loadSampleAudioData()
        
        let result = try await sttClient.transcribeFile(
            fileData: audioData,
            fileName: "sample-audio.wav",
            language: "en"
        )
        
        validateTranscriptionResponse(result)
        print("Transcription result: \(result.transcript)")
    }
    
    func testTranscribeFileWithVadConfig() async throws {
        let httpClient = HTTPClient()
        
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let sttClient = createSTTClient(sessionToken: sessionResponse.sessionToken)
        
        let vadConfig = VadConfig(
            threshold: 0.5,
            minSpeechMs: 100.0,
            minSilenceMs: 200.0,
            maxSegmentMs: 5000.0
        )
        
        let audioData = try loadSampleAudioData()
        
        let response = try await sttClient.transcribeFile(
            fileData: audioData,
            fileName: "sample-audio.wav",
            language: "en",
            keywords: ["test": "vad"],
            vadConfig: vadConfig
        )
        
        validateTranscriptionResponse(response)
        XCTAssertGreaterThan(response.segments.count, 0, "Should have speech segments")
    }
    
    func testTranscribeFrenchAudioFile() async throws {
        let httpClient = HTTPClient()
        
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let sttClient = createSTTClient(sessionToken: sessionResponse.sessionToken)
        
        let frenchAudioData = try loadFrenchAudioData()
        
        let result = try await sttClient.transcribeFile(
            fileData: frenchAudioData,
            fileName: "French1.mp3",
            language: "fr"
        )
        
        validateTranscriptionResponse(result)
        print("French transcription result: \(result.transcript)")
        
        // Verify that we got a French transcription
        XCTAssertFalse(result.transcript.isEmpty, "French transcript should not be empty")
        XCTAssertFalse(result.rawTranscript.isEmpty, "French raw transcript should not be empty")
        
        // Check if we have segments
        if !result.segments.isEmpty {
            print("French transcription segments: \(result.segments.count)")
        }
    }    
}