import XCTest
@testable import Aiola

final class TTSClientTests: XCTestCase {
    
    func testSynthesizeSuccess() async throws {
        let mockHTTPClient = MockHTTPClient()
        let ttsClient = TestClientFactory.createTTSClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTTSMocks(mockHTTPClient: mockHTTPClient)
        
        let result = try await ttsClient.synthesize(
            text: "Hello world",
            voice: "en-US-Standard-A",
            language: "en"
        )
        
        XCTAssertEqual(result, "mock audio data".data(using: .utf8)!)
        
        XCTAssertEqual(mockHTTPClient.capturedRequests.count, 3)
        
        let ttsRequest = mockHTTPClient.capturedRequests[2]
        XCTAssertEqual(ttsRequest.url, "\(TestConstants.baseURL)/api/tts/synthesize")
        XCTAssertEqual(ttsRequest.method, "POST")
        XCTAssertEqual(ttsRequest.headers["Authorization"], "Bearer \(TestConstants.jwtToken)")
        XCTAssertEqual(ttsRequest.headers["Accept"], "audio/*")
        
        guard let body = ttsRequest.body as? [String: Any] else {
            XCTFail("Request body should be a dictionary")
            return
        }
        XCTAssertEqual(body["text"] as? String, "Hello world")
        XCTAssertEqual(body["voice"] as? String, "en-US-Standard-A")
        XCTAssertEqual(body["language"] as? String, "en")
    }
    
    func testSynthesizeWithDefaultParameters() async throws {
        let mockHTTPClient = MockHTTPClient()
        let ttsClient = TestClientFactory.createTTSClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulTTSMocks(mockHTTPClient: mockHTTPClient)
        
        let result = try await ttsClient.synthesize(
            text: "Hello world",
            voice: "en-US-Standard-A"
        )
        
        XCTAssertEqual(result, "mock audio data".data(using: .utf8)!)
        
        let ttsRequest = mockHTTPClient.capturedRequests[2]
        let body = ttsRequest.body as! [String: Any]
        XCTAssertEqual(body["text"] as? String, "Hello world")
        XCTAssertEqual(body["voice"] as? String, "en-US-Standard-A")
        XCTAssertNil(body["language"])
    }
    
    func testSynthesizeWithEmptyText() async throws {
        let mockHTTPClient = MockHTTPClient()
        let ttsClient = TestClientFactory.createTTSClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        do {
            _ = try await ttsClient.synthesize(text: "", voice: "en-US-Standard-A")
            XCTFail("Should throw error for empty text")
        } catch let error as AiolaError {
            if case .validationError(let message) = error {
                XCTAssertTrue(message.contains("Text cannot be empty"))
            } else {
                XCTFail("Expected validationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testSynthesizeWithNetworkError() async throws {
        let mockHTTPClient = MockHTTPClient()
        let ttsClient = TestClientFactory.createTTSClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        mockHTTPClient.setMockError(
            for: "\(TestConstants.baseURL)/api/tts/synthesize",
            method: "POST",
            error: URLError(.notConnectedToInternet)
        )
        
        do {
            _ = try await ttsClient.synthesize(text: "Hello", voice: "en-US-Standard-A")
            XCTFail("Should throw error for network failure")
        } catch let error as AiolaError {
            if case .connectionError(let message) = error {
                XCTAssertTrue(message.contains("Network error during TTS synthesis"))
            } else {
                XCTFail("Expected connectionError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testStreamSuccess() async throws {
        let mockHTTPClient = MockHTTPClient()
        let ttsClient = TestClientFactory.createTTSClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let mockChunks = [
            Data("audio_chunk_1".utf8),
            Data("audio_chunk_2".utf8),
            Data("audio_chunk_3".utf8)
        ]
        mockHTTPClient.setMockStreamResponse(
            for: "\(TestConstants.baseURL)/api/tts/stream",
            method: "POST",
            chunks: mockChunks
        )
        
        let audioChunks = try await ttsClient.stream(
            text: "Hello world",
            voice: "en-US-Standard-A",
            language: "en"
        )
        
        XCTAssertEqual(audioChunks.count, 3)
        XCTAssertEqual(audioChunks[0], mockChunks[0])
        XCTAssertEqual(audioChunks[1], mockChunks[1])
        XCTAssertEqual(audioChunks[2], mockChunks[2])
        
        XCTAssertEqual(mockHTTPClient.capturedStreamRequests.count, 1)
        
        let streamRequest = mockHTTPClient.capturedStreamRequests[0]
        XCTAssertEqual(streamRequest.url, "\(TestConstants.baseURL)/api/tts/stream")
        XCTAssertEqual(streamRequest.method, "POST")
        XCTAssertEqual(streamRequest.headers["Authorization"], "Bearer \(TestConstants.jwtToken)")
        XCTAssertEqual(streamRequest.headers["Accept"], "audio/*")
        
        guard let body = streamRequest.body as? [String: Any] else {
            XCTFail("Request body should be a dictionary")
            return
        }
        XCTAssertEqual(body["text"] as? String, "Hello world")
        XCTAssertEqual(body["voice"] as? String, "en-US-Standard-A")
        XCTAssertEqual(body["language"] as? String, "en")
    }
    
    func testStreamWithDefaultLanguage() async throws {
        let mockHTTPClient = MockHTTPClient()
        let ttsClient = TestClientFactory.createTTSClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        let mockChunks = [
            Data("audio_chunk_1".utf8),
            Data("audio_chunk_2".utf8)
        ]
        mockHTTPClient.setMockStreamResponse(
            for: "\(TestConstants.baseURL)/api/tts/stream",
            method: "POST",
            chunks: mockChunks
        )
        
        let audioChunks = try await ttsClient.stream(
            text: "Hello world",
            voice: "en-US-Standard-A"
        )
        
        XCTAssertEqual(audioChunks.count, 2)
        
        let streamRequest = mockHTTPClient.capturedStreamRequests[0]
        let body = streamRequest.body as! [String: Any]
        XCTAssertEqual(body["text"] as? String, "Hello world")
        XCTAssertEqual(body["voice"] as? String, "en-US-Standard-A")
        XCTAssertNil(body["language"])
    }
    
    func testStreamWithEmptyText() async throws {
        let mockHTTPClient = MockHTTPClient()
        let ttsClient = TestClientFactory.createTTSClient(httpClient: mockHTTPClient)
        
        TestMockSetup.setupSuccessfulAuthMocks(mockHTTPClient: mockHTTPClient)
        
        do {
            _ = try await ttsClient.stream(text: "", voice: "en-US-Standard-A")
            XCTFail("Should throw error for empty text")
        } catch let error as AiolaError {
            if case .validationError(let message) = error {
                XCTAssertTrue(message.contains("Text cannot be empty"))
            } else {
                XCTFail("Expected validationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
}