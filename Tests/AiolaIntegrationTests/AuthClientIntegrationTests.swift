import XCTest
@testable import Aiola

final class AuthClientIntegrationTests: XCTestCase {
    
    
    private func validateSessionResponse(_ response: CreateSessionResponse) {
        XCTAssertFalse(response.sessionToken.isEmpty)
        XCTAssertFalse(response.sessionID.isEmpty)
        XCTAssertGreaterThan(response.sessionToken.count, 100)
    }
    
    func testRealAPITokenGeneration() async throws {
        
        let response = try await AuthClient.createSession(
            apiKey: IntegrationTestConfig.apiKey,
            authBaseURL: IntegrationTestConfig.devAuthBaseURL,
            workflowID: IntegrationTestConfig.devWorkflowID
        )
        
        validateSessionResponse(response)
    }
}
