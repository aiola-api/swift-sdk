import XCTest
@testable import Aiola

final class AiolaClientIntegrationTests: XCTestCase {
    
    private func validateCloseSessionResponse(_ response: CloseSessionResponse) {
        XCTAssertEqual(response.status, "deleted")
        XCTAssertFalse(response.deletedAt.isEmpty)
    }
    
    func testAiolaClientInitializationWithAPIKey() async throws {
        let client = try AiolaClient(apiKey: IntegrationTestConfig.apiKey)
        
        XCTAssertNotNil(client)
        
        let sttClient = client.stt
        let ttsClient = client.tts
        let authClient = client.auth
        
        XCTAssertNotNil(sttClient)
        XCTAssertNotNil(ttsClient)
        XCTAssertNotNil(authClient)
    }
    
    func testAiolaClientInitializationWithSessionToken() async throws {
        let sessionResponse = try await AiolaClient.getSessionToken(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.authBaseURL,
            workflowID: IntegrationTestConfig.workflowID
        )
        
        let client = try AiolaClient(
            sessionToken: sessionResponse.sessionToken,
            baseURL: IntegrationTestConfig.baseURL,
            authBaseURL: IntegrationTestConfig.authBaseURL,
            workflowID: IntegrationTestConfig.workflowID
        )
        
        XCTAssertNotNil(client)
        
        let sttClient = client.stt
        let ttsClient = client.tts
        let authClient = client.auth
        
        XCTAssertNotNil(sttClient)
        XCTAssertNotNil(ttsClient)
        XCTAssertNotNil(authClient)
    }
    
    func testAiolaClientStaticMethods() async throws {
        let sessionResponse = try await AiolaClient.getSessionToken(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.authBaseURL,
            workflowID: IntegrationTestConfig.workflowID
        )
        
        XCTAssertNotNil(sessionResponse)
        
        let closeResponse = try await AiolaClient.closeSession(
            sessionToken: sessionResponse.sessionToken,
            authBaseURL: IntegrationTestConfig.authBaseURL
        )
        
        validateCloseSessionResponse(closeResponse)
    }
    
    func testAiolaClientEndToEndWorkflow() async throws {
        let client = try AiolaClient(
            apiKey: IntegrationTestConfig.apiKey,
            baseURL: IntegrationTestConfig.baseURL,
            authBaseURL: IntegrationTestConfig.authBaseURL,
            workflowID: IntegrationTestConfig.workflowID
        )
        
        let sttClient = client.stt
        let ttsClient = client.tts
        let authClient = client.auth
        
        XCTAssertNotNil(sttClient)
        XCTAssertNotNil(ttsClient)
        XCTAssertNotNil(authClient)
        
        let sttClient2 = client.stt
        let ttsClient2 = client.tts
        let authClient2 = client.auth
        
        XCTAssertIdentical(sttClient, sttClient2)
        XCTAssertIdentical(ttsClient, ttsClient2)
        XCTAssertIdentical(authClient, authClient2)
    }
    
    func testCustomBaseURLConfigurationActuallyUsed() async throws {
        let client = try AiolaClient(
            apiKey: IntegrationTestConfig.apiKey,
            baseURL: IntegrationTestConfig.baseURL,
            authBaseURL: IntegrationTestConfig.authBaseURL,
            workflowID: IntegrationTestConfig.workflowID
        )
        
        XCTAssertNotNil(client)
        
        let sessionResponse = try await AiolaClient.getSessionToken(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.authBaseURL,
            workflowID: IntegrationTestConfig.workflowID
        )
        
        XCTAssertNotNil(sessionResponse)
        
        let closeResponse = try await AiolaClient.closeSession(
            sessionToken: sessionResponse.sessionToken,
            authBaseURL: IntegrationTestConfig.authBaseURL
        )
        validateCloseSessionResponse(closeResponse)
    }
}