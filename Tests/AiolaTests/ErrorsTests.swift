import XCTest
@testable import Aiola

final class ErrorsTests: XCTestCase {
    
    func testErrorThrowingAndCatching() {
        do {
            throw AiolaError.networkError("Connection failed")
        } catch let error as AiolaError {
            XCTAssertEqual(error, AiolaError.networkError("Connection failed"))
        } catch {
            XCTFail("Expected AiolaError but got \(type(of: error))")
        }
        
        do {
            throw AiolaError.serverError("Internal error", 500)
        } catch let error as AiolaError {
            XCTAssertEqual(error, AiolaError.serverError("Internal error", 500))
        } catch {
            XCTFail("Expected AiolaError but got \(type(of: error))")
        }
    }
    
    func testFromResponseWithJSONError() {
        let jsonData = """
        {
            "error": {
                "message": "Invalid API key"
            }
        }
        """.data(using: .utf8)!
        
        let response = HTTPURLResponse(
            url: URL(string: TestConstants.baseURL)!,
            statusCode: 401,
            httpVersion: nil,
            headerFields: nil
        )!
        
        let error = AiolaError.fromResponse(response, data: jsonData)
        
        if case .authenticationError(let message) = error {
            XCTAssertEqual(message, "Invalid API key")
        } else {
            XCTFail("Expected authenticationError but got \(error)")
        }
    }
    
    func testFromResponseWithInvalidJSON() {
        let invalidJsonData = "{ invalid json }".data(using: .utf8)!
        
        let response = HTTPURLResponse(
            url: URL(string: TestConstants.baseURL)!,
            statusCode: 400,
            httpVersion: nil,
            headerFields: nil
        )!
        
        let error = AiolaError.fromResponse(response, data: invalidJsonData)
        
        if case .serverError(let message, let statusCode) = error {
            XCTAssertEqual(message, "{ invalid json }")
            XCTAssertEqual(statusCode, 400)
        } else {
            XCTFail("Expected serverError but got \(error)")
        }
    }
    
    func testFromResponseWithNoData() {
        let response = HTTPURLResponse(
            url: URL(string: TestConstants.baseURL)!,
            statusCode: 500,
            httpVersion: nil,
            headerFields: nil
        )!
        
        let error = AiolaError.fromResponse(response, data: nil)
        
        if case .serverError(let message, let statusCode) = error {
            XCTAssertEqual(message, "Request failed with status 500")
            XCTAssertEqual(statusCode, 500)
        } else {
            XCTFail("Expected serverError but got \(error)")
        }
    }
}