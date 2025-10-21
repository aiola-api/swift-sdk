import XCTest
@testable import Aiola

final class AuthClientTests: XCTestCase {
    
    func testCreateSessionWithEmptyAPIKey() async throws {
        do {
            _ = try await AuthClient.createSession(
                apiKey: "",
                authBaseURL: TestConstants.authBaseURL,
                workflowID: TestConstants.workflowID
            )
            XCTFail("Should throw error for empty API key")
        } catch let error as AiolaError {
            if case .validationError = error {
                // Test passes - we got the expected error type
            } else {
                XCTFail("Expected validationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testCloseSessionWithEmptyToken() async throws {
        do {
            _ = try await AuthClient.closeSession(
                sessionToken: "",
                authBaseURL: TestConstants.authBaseURL
            )
            XCTFail("Should throw error for empty session token")
        } catch let error as AiolaError {
            if case .validationError(let message) = error {
                XCTAssertEqual(message, "Session token is required to close session")
            } else {
                XCTFail("Expected validationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testValidTokenCaching() async throws {
        let authClient = TestClientFactory.createAuthClient(httpClient: MockHTTPClient())
        let validToken = TestJWTFactory.createValidJWTToken()
        
        let result = try await authClient.getSessionToken(sessionToken: validToken, apiKey: nil)
        XCTAssertEqual(result, validToken)
        
        let cachedResult = try await authClient.getSessionToken(sessionToken: nil, apiKey: nil)
        XCTAssertEqual(cachedResult, validToken)
    }
    
    func testExpiredTokenRejection() async throws {
        let authClient = TestClientFactory.createAuthClient(httpClient: MockHTTPClient())
        let expiredToken = TestJWTFactory.createExpiredJWTToken()
        
        do {
            _ = try await authClient.getSessionToken(sessionToken: expiredToken, apiKey: nil)
            XCTFail("Should throw error for expired token")
        } catch let error as AiolaError {
            if case .validationError(let message) = error {
                XCTAssertTrue(message.contains("No valid credentials provided"))
            } else {
                XCTFail("Expected validationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testInvalidJWTFormat() async throws {
        let authClient = TestClientFactory.createAuthClient(httpClient: MockHTTPClient())
        let invalidToken = "invalid.jwt.format"
        
        do {
            _ = try await authClient.getSessionToken(sessionToken: invalidToken, apiKey: nil)
            XCTFail("Should throw error for invalid JWT format")
        } catch let error as AiolaError {
            if case .validationError(let message) = error {
                XCTAssertTrue(message.contains("No valid credentials provided"))
            } else {
                XCTFail("Expected validationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testClearSession() async throws {
        let authClient = TestClientFactory.createAuthClient(httpClient: MockHTTPClient())
        let validToken = TestJWTFactory.createValidJWTToken()
        
        _ = try await authClient.getSessionToken(sessionToken: validToken, apiKey: nil)
        
        authClient.clearSession()
        
        do {
            _ = try await authClient.getSessionToken(sessionToken: nil, apiKey: nil)
            XCTFail("Should throw error when no credentials are provided")
        } catch let error as AiolaError {
            if case .validationError(let message) = error {
                XCTAssertTrue(message.contains("No valid credentials provided"))
            } else {
                XCTFail("Expected validationError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    func testCreateSessionSuccess() async throws {
        let mockHTTPClient = MockHTTPClient()
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: mockHTTPClient
        )
        
        setupSuccessfulTokenMocks(mockHTTPClient: mockHTTPClient)
        
        let result = try await authClient.getSessionToken(sessionToken: nil, apiKey: TestConstants.apiKey)
        
        XCTAssertFalse(result.isEmpty)
        XCTAssertTrue(result.hasPrefix("eyJ"))
        
        XCTAssertEqual(mockHTTPClient.capturedRequests.count, 2)
        XCTAssertEqual(mockHTTPClient.capturedRequests[0].method, "POST")
        XCTAssertEqual(mockHTTPClient.capturedRequests[0].url, "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token")
        XCTAssertEqual(mockHTTPClient.capturedRequests[1].method, "POST")
        XCTAssertEqual(mockHTTPClient.capturedRequests[1].url, "\(TestConstants.authBaseURL)/voip-auth/session")
    }
    
    func testNetworkFailure() async throws {
        let mockHTTPClient = MockHTTPClient()
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: mockHTTPClient
        )
        
        mockHTTPClient.setMockError(for: "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token", method: "POST", error: AiolaError.connectionError("Network failure"))
        
        do {
            _ = try await authClient.getSessionToken(sessionToken: nil, apiKey: TestConstants.apiKey)
            XCTFail("Should throw error for network failure")
        } catch {
            // Expected to fail
            XCTAssertTrue(error is AiolaError)
        }
    }
    
    func testAuthenticationError() async throws {
        let mockHTTPClient = MockHTTPClient()
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: mockHTTPClient
        )
        
        mockHTTPClient.setMockError(for: "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token", method: "POST", error: AiolaError.serverError("Unauthorized", 401))
        
        do {
            _ = try await authClient.getSessionToken(sessionToken: nil, apiKey: "invalid-api-key")
            XCTFail("Should throw error for invalid API key")
        } catch {
            // Expected to fail
            XCTAssertTrue(error is AiolaError)
        }
    }
    
    func testInvalidJSONResponse() async throws {
        let mockHTTPClient = MockHTTPClient()
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: mockHTTPClient
        )
        
        mockHTTPClient.setMockError(for: "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token", method: "POST", error: AiolaError.serverError("Invalid JSON response", 200))
        
        do {
            _ = try await authClient.getSessionToken(sessionToken: nil, apiKey: TestConstants.apiKey)
            XCTFail("Should throw error for invalid JSON")
        } catch {
            // Expected to fail
            XCTAssertTrue(error is AiolaError)
        }
    }
    
    func testMissingTokenInResponse() async throws {
        let mockHTTPClient = MockHTTPClient()
        let authClient = AuthClient(
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            httpClient: mockHTTPClient
        )
        
        let invalidResponse = [
            "context": [
                "otherField": "value"
            ]
        ]
        
        mockHTTPClient.setMockResponse(for: "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token", method: "POST", response: invalidResponse)
        
        do {
            _ = try await authClient.getSessionToken(sessionToken: nil, apiKey: TestConstants.apiKey)
            XCTFail("Should throw error for missing token")
        } catch let error as AiolaError {
            if case .serverError(let message, _) = error {
                XCTAssertTrue(message.contains("Invalid token response"))
            } else {
                XCTFail("Expected serverError but got \(error)")
            }
        } catch {
            XCTFail("Expected AiolaError but got \(error)")
        }
    }
    
    private func setupSuccessfulTokenMocks(mockHTTPClient: MockHTTPClient) {
        let tokenResponse = [
            "context": [
                "token": "temp-token-123"
            ]
        ]
        
        let validJWT = TestJWTFactory.createValidJWTToken()
        let sessionResponse = [
            "jwt": validJWT,
            "sessionId": "session-456"
        ]
        
        mockHTTPClient.setMockResponse(for: "\(TestConstants.authBaseURL)/voip-auth/apiKey2Token", method: "POST", response: tokenResponse)
        mockHTTPClient.setMockResponse(for: "\(TestConstants.authBaseURL)/voip-auth/session", method: "POST", response: sessionResponse)
    }
}