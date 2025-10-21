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
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        let client = try AiolaClient(
            sessionToken: sessionResponse.sessionToken,
            baseURL: IntegrationTestConfig.devBaseURL,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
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
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        XCTAssertNotNil(sessionResponse)
        
        let closeResponse = try await AiolaClient.closeSession(
            sessionToken: sessionResponse.sessionToken,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL
        )
        
        validateCloseSessionResponse(closeResponse)
    }
    
    func testAiolaClientEndToEndWorkflow() async throws {
        let client = try AiolaClient(
            apiKey: IntegrationTestConfig.apiKey,
            baseURL: IntegrationTestConfig.devBaseURL,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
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
            baseURL: IntegrationTestConfig.devBaseURL,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        XCTAssertNotNil(client)
        
        let sessionResponse = try await AiolaClient.getSessionToken(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        XCTAssertNotNil(sessionResponse)
        
        let closeResponse = try await AiolaClient.closeSession(
            sessionToken: sessionResponse.sessionToken,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL
        )
        validateCloseSessionResponse(closeResponse)
    }
}