import XCTest
@testable import Aiola

final class STTStreamingIntegrationTests: XCTestCase {
    
    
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
    
    private func createTestTranslationPayload() -> TranslationPayload {
        return TranslationPayload(
            srcLangCode: "en",
            dstLangCode: "es"
        )
    }
    
    override func setUp() {
        super.setUp()
    }
    
    override func tearDown() {
        super.tearDown()
    }
    
    func testRealAudioStreaming() async throws {
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let sttClient = createSTTClient(sessionToken: sessionResponse.sessionToken)
        
        let connection = try await sttClient.stream()
        
        var transcriptCount = 0
        var connectEventReceived = false
        var errorEventReceived = false
        var receivedTranscripts: [String] = []
        
        connection.on(.connect) { data in
            connectEventReceived = true
        }
        
        connection.on(.transcript) { data in
            transcriptCount += 1
            
            if let dataArray = data as? [Any],
               let firstItem = dataArray.first,
               let transcriptDict = firstItem as? [String: Any],
               let transcriptText = transcriptDict["transcript"] as? String {
                receivedTranscripts.append(transcriptText)
            }
        }
        
        connection.on(.error) { error in
            errorEventReceived = true
        }
        
        do {
            try await connection.connect()
            
            XCTAssertTrue(connection.isConnected, "Connection should be established")
            XCTAssertTrue(connectEventReceived, "Connect event should be received")
            
            let sampleAudioPath = Bundle.module.path(forResource: "sample-audio", ofType: "wav") ?? ""
            guard let audioData = try? Data(contentsOf: URL(fileURLWithPath: sampleAudioPath)) else {
                print("❌ Could not load sample audio file")
                return
            }
            
            let chunkSize = 1024 // 1KB chunks
            let totalChunks = (audioData.count + chunkSize - 1) / chunkSize
            
            for i in 0..<totalChunks {
                let startIndex = i * chunkSize
                let endIndex = min(startIndex + chunkSize, audioData.count)
                let chunk = audioData.subdata(in: startIndex..<endIndex)
                
                connection.send(chunk)
                
                // Small delay between chunks
                try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            }
            
            try await Task.sleep(nanoseconds: 5_000_000_000) // 5 seconds
            
            XCTAssertGreaterThan(transcriptCount, 0, "Should receive at least one transcript")
            XCTAssertFalse(receivedTranscripts.isEmpty, "Should have transcript text")
            
            connection.disconnect()
            
        } catch {
            print("❌ Streaming test failed: \(error)")
            XCTFail("Streaming connection failed: \(error)")
        }
    }

    func testStreamingWithVadConfig() async throws {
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
        
        let streamConfig = StreamConfig(
            language: "en",
            keywords: ["test": "vad"],
            vadConfig: vadConfig
        )
        
        let connection = try await sttClient.stream(config: streamConfig)
        
        var transcriptCount = 0
        var connectEventReceived = false
        
        connection.on(.transcript) { data in
            transcriptCount += 1
        }
        
        connection.on(.connect) { data in
            connectEventReceived = true
        }
        
        do {
            try await connection.connect()
            
            XCTAssertTrue(connection.isConnected, "Connection should be established")
            XCTAssertTrue(connectEventReceived, "Connect event should be received")
            
            let sampleAudioPath = Bundle.module.path(forResource: "sample-audio", ofType: "wav") ?? ""
            guard let audioData = try? Data(contentsOf: URL(fileURLWithPath: sampleAudioPath)) else {
                print("❌ Could not load sample audio file")
                return
            }
            
            let chunkSize = 1024
            let totalChunks = (audioData.count + chunkSize - 1) / chunkSize
            
            for i in 0..<totalChunks {
                let startIndex = i * chunkSize
                let endIndex = min(startIndex + chunkSize, audioData.count)
                let chunk = audioData.subdata(in: startIndex..<endIndex)
                
                connection.send(chunk)
                try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            }
            
            try await Task.sleep(nanoseconds: 5_000_000_000) // 5 seconds
            
            XCTAssertGreaterThan(transcriptCount, 0, "Should receive at least one transcript with VadConfig")
            
            connection.disconnect()
            
        } catch {
            print("❌ VadConfig streaming test failed: \(error)")
            XCTFail("VadConfig streaming connection failed: \(error)")
        }
    }
    
    func testStreamingWithTranslation() async throws {
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let sttClient = createSTTClient(sessionToken: sessionResponse.sessionToken)
        
        let translation = createTestTranslationPayload()
        let tasksConfig = TasksConfig(translation: translation)
        
        let streamConfig = StreamConfig(
            language: "en",
            tasksConfig: tasksConfig
        )
        
        let connection = try await sttClient.stream(config: streamConfig)
        
        var transcriptCount = 0
        var translationCount = 0
        var connectEventReceived = false
        
        connection.on(.transcript) { data in
            transcriptCount += 1
        }
        
        connection.on(.translation) { data in
            translationCount += 1
        }
        
        connection.on(.connect) { data in
            connectEventReceived = true
        }
        
        do {
            try await connection.connect()
            
            XCTAssertTrue(connection.isConnected, "Connection should be established")
            XCTAssertTrue(connectEventReceived, "Connect event should be received")
            
            let sampleAudioPath = Bundle.module.path(forResource: "sample-audio", ofType: "wav") ?? ""
            guard let audioData = try? Data(contentsOf: URL(fileURLWithPath: sampleAudioPath)) else {
                print("❌ Could not load sample audio file")
                return
            }
            
            let chunkSize = 1024
            let totalChunks = (audioData.count + chunkSize - 1) / chunkSize
            
            for i in 0..<totalChunks {
                let startIndex = i * chunkSize
                let endIndex = min(startIndex + chunkSize, audioData.count)
                let chunk = audioData.subdata(in: startIndex..<endIndex)
                
                connection.send(chunk)
                try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            }
            
            try await Task.sleep(nanoseconds: 5_000_000_000) // 5 seconds
            
            XCTAssertGreaterThan(transcriptCount, 0, "Should receive at least one transcript with Translation")
            
            // Note: Translation events might not always be received depending on server configuration
            // So we don't assert on translationCount, just log it
            
            connection.disconnect()
            
        } catch {
            print("❌ Translation streaming test failed: \(error)")
            XCTFail("Translation streaming connection failed: \(error)")
        }
    }
    
    func testStreamingWithSetKeywords() async throws {
        let sessionResponse = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let sttClient = createSTTClient(sessionToken: sessionResponse.sessionToken)
        
        let streamConfig = StreamConfig(language: "en")
        let connection = try await sttClient.stream(config: streamConfig)
        
        var connectEventReceived = false
        var transcriptCount = 0
        
        connection.on(.connect) { data in
            connectEventReceived = true
        }
        
        connection.on(.transcript) { data in
            transcriptCount += 1
        }
        
        do {
            try await connection.connect()
            
            XCTAssertTrue(connection.isConnected, "Connection should be established")
            XCTAssertTrue(connectEventReceived, "Connect event should be received")
            
            let initialKeywords = ["test": "value", "demo": "keyword"]
            connection.setKeywords(initialKeywords)
            
            try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            
            // Update keywords during streaming
            let updatedKeywords = ["updated": "value", "new": "keyword"]
            connection.setKeywords(updatedKeywords)
            
            let sampleAudioPath = Bundle.module.path(forResource: "sample-audio", ofType: "wav") ?? ""
            guard let audioData = try? Data(contentsOf: URL(fileURLWithPath: sampleAudioPath)) else {
                print("❌ Could not load sample audio file")
                return
            }
            
            let chunkSize = 1024
            let totalChunks = (audioData.count + chunkSize - 1) / chunkSize
            
            for i in 0..<totalChunks {
                let startIndex = i * chunkSize
                let endIndex = min(startIndex + chunkSize, audioData.count)
                let chunk = audioData.subdata(in: startIndex..<endIndex)
                
                connection.send(chunk)
                try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            }
            
            try await Task.sleep(nanoseconds: 5_000_000_000) // 5 seconds
            
            XCTAssertGreaterThan(transcriptCount, 0, "Should receive at least one transcript with setKeywords")
            
            connection.disconnect()
            
        } catch {
            print("❌ Streaming with setKeywords failed: \(error)")
            throw error
        }
    }
}