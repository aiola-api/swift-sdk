import XCTest
@testable import Aiola

final class AiolaClientTests: XCTestCase {
    
    
    func testInitWithAPIKey() throws { 
        let client = try AiolaClient(
            apiKey: TestConstants.apiKey,
            baseURL: TestConstants.baseURL,
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID
        )
        
        XCTAssertNotNil(client, "Client should be created successfully")
    }
    
    func testInitWithSessionToken() throws {
        let client = try AiolaClient(
            sessionToken: TestConstants.sessionToken,
            baseURL: TestConstants.baseURL,
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID
        )
        
        XCTAssertNotNil(client, "Client should be created successfully")
    }
    
    func testInitWithNeitherAPIKeyNorSessionToken() {
        XCTAssertThrowsError(try AiolaClient()) { error in
            if let aiolaError = error as? AiolaError {
                switch aiolaError {
                case .validationError(let message):
                    XCTAssertTrue(message.contains("Either apiKey or sessionToken must be provided"))
                default:
                    XCTFail("Expected validationError")
                }
            } else {
                XCTFail("Expected AiolaError")
            }
        }
    }
    
    func testAiolaClientOptionsWithAPIKey() {
        let options = AiolaClientOptions(
            apiKey: TestConstants.apiKey,
            baseURL: TestConstants.baseURL,
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            timeout: 30.0
        )
        
        XCTAssertEqual(options.apiKey, TestConstants.apiKey)
        XCTAssertEqual(options.sessionToken, nil)
        XCTAssertEqual(options.baseURL, TestConstants.baseURL)
        XCTAssertEqual(options.authBaseURL, TestConstants.authBaseURL)
        XCTAssertEqual(options.workflowID, TestConstants.workflowID)
        XCTAssertEqual(options.timeout, 30.0)
    }
    
    func testAiolaClientOptionsWithSessionToken() {
        let options = AiolaClientOptions(
            sessionToken: TestConstants.sessionToken,
            baseURL: TestConstants.baseURL,
            authBaseURL: TestConstants.authBaseURL,
            workflowID: TestConstants.workflowID,
            timeout: 45.0
        )
        
        XCTAssertEqual(options.apiKey, nil)
        XCTAssertEqual(options.sessionToken, TestConstants.sessionToken)
        XCTAssertEqual(options.baseURL, TestConstants.baseURL)
        XCTAssertEqual(options.authBaseURL, TestConstants.authBaseURL)
        XCTAssertEqual(options.workflowID, TestConstants.workflowID)
        XCTAssertEqual(options.timeout, 45.0)
    }
    
    func testDefaultConfigurationValues() {
        let options = AiolaClientOptions(apiKey: TestConstants.apiKey)
        
        XCTAssertEqual(options.apiKey, TestConstants.apiKey)
        XCTAssertEqual(options.baseURL, Configuration.defaultBaseURL)
        XCTAssertEqual(options.authBaseURL, Configuration.defaultAuthBaseURL)
        XCTAssertEqual(options.workflowID, Configuration.defaultWorkflowID)
        XCTAssertEqual(options.timeout, Configuration.defaultHTTPTimeout)
    }
    
    func testCustomTimeoutConfiguration() {
        let customTimeout: TimeInterval = 60.0
        let options = AiolaClientOptions(
            apiKey: TestConstants.apiKey,
            timeout: customTimeout
        )
        
        XCTAssertEqual(options.timeout, customTimeout)
    }
    
    func testCustomWorkflowIDConfiguration() {
        let customWorkflowID = "custom-workflow-789"
        let options = AiolaClientOptions(
            apiKey: TestConstants.apiKey,
            workflowID: customWorkflowID
        )
        
        XCTAssertEqual(options.workflowID, customWorkflowID)
    }
    
    func testCustomBaseURLConfiguration() {
        let customBaseURL = "https://custom.api.com"
        let customAuthBaseURL = "https://custom.auth.com"
        
        let options = AiolaClientOptions(
            apiKey: TestConstants.apiKey,
            baseURL: customBaseURL,
            authBaseURL: customAuthBaseURL
        )
        
        XCTAssertEqual(options.baseURL, customBaseURL)
        XCTAssertEqual(options.authBaseURL, customAuthBaseURL)
    }
    
    func testLazyLoadingOfClients() throws {
        let client = try AiolaClient(apiKey: TestConstants.apiKey)
        
        let stt1 = client.stt
        let tts1 = client.tts
        let auth1 = client.auth
        
        let stt2 = client.stt
        let tts2 = client.tts
        let auth2 = client.auth
        
        XCTAssertIdentical(stt1, stt2, "STT client should be reused")
        XCTAssertIdentical(tts1, tts2, "TTS client should be reused")
        XCTAssertIdentical(auth1, auth2, "Auth client should be reused")
    }
}
