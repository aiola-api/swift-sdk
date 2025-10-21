import Foundation
@testable import Aiola

class MockHTTPClient: HTTPClientProtocol, @unchecked Sendable {
    
    private var mockRequestResponses: [String: [String: Any]] = [:]
    private var mockRequestErrors: [String: Error] = [:]
    private var mockUploadResponses: [String: [String: Any]] = [:]
    private var mockUploadErrors: [String: Error] = [:]
    private var mockStreamResponses: [String: [Data]] = [:]
    private var mockStreamErrors: [String: Error] = [:]
    
    var capturedRequests: [(url: String, method: String, headers: [String: String], body: [String: Any]?)] = []
    var capturedUploads: [(url: String, method: String, headers: [String: String], formData: [String: Any], fileData: Data, fileName: String, mimeType: String)] = []
    var capturedStreamRequests: [(url: String, method: String, headers: [String: String], body: [String: Any]?)] = []
    
    private func createKey(method: String, url: String) -> String {
        return "\(method):\(url)"
    }
    
    private func handleMock<T>(
        method: String,
        url: String,
        errors: [String: Error],
        responses: [String: T],
        defaultError: String
    ) throws -> T {
        let key = createKey(method: method, url: url)
        
        if let error = errors[key] {
            throw error
        }
        
        if let response = responses[key] {
            return response
        }
        
        throw AiolaError.serverError("\(defaultError) \(key)", 500)
    }
    
    func request(
        url: String,
        method: String,
        headers: [String: String],
        body: [String: Any]?
    ) async throws -> [String: Any] {
        capturedRequests.append((url: url, method: method, headers: headers, body: body))
        return try handleMock(
            method: method,
            url: url,
            errors: mockRequestErrors,
            responses: mockRequestResponses,
            defaultError: "No mock response set for"
        )
    }
    
    func requestBinary(
        url: String,
        method: String,
        headers: [String: String],
        body: [String: Any]?
    ) async throws -> Data {
        capturedRequests.append((url: url, method: method, headers: headers, body: body))
        
        do {
            let response = try handleMock(
                method: method,
                url: url,
                errors: mockRequestErrors,
                responses: mockRequestResponses,
                defaultError: "No mock response set for"
            )
            
            if let audioData = response["audio_data"] as? Data {
                return audioData
            }
        } catch {
            throw error
        }
        
        return Data("mock_audio_data".utf8)
    }
    
    func requestBinaryStream(
        url: String,
        method: String,
        headers: [String: String],
        body: [String: Any]?
    ) async throws -> [Data] {
        capturedStreamRequests.append((url: url, method: method, headers: headers, body: body))
        
        return try handleMock(
            method: method,
            url: url,
            errors: mockStreamErrors,
            responses: mockStreamResponses,
            defaultError: "No mock response set for"
        )
    }
    
    func uploadMultipart(
        url: String,
        method: String,
        headers: [String: String],
        formData: [String: Any],
        fileData: Data,
        fileName: String,
        mimeType: String
    ) async throws -> [String: Any] {
        capturedUploads.append((url: url, method: method, headers: headers, formData: formData, fileData: fileData, fileName: fileName, mimeType: mimeType))
        
        return try handleMock(
            method: method,
            url: url,
            errors: mockUploadErrors,
            responses: mockUploadResponses,
            defaultError: "No mock upload response set for"
        )
    }
    
    func setMockResponse(for url: String, method: String, response: [String: Any]) {
        mockRequestResponses[createKey(method: method, url: url)] = response
    }
    
    func setMockError(for url: String, method: String, error: Error) {
        mockRequestErrors[createKey(method: method, url: url)] = error
    }
    
    func setMockUploadResponse(for url: String, method: String, response: [String: Any]) {
        mockUploadResponses[createKey(method: method, url: url)] = response
    }
    
    func setMockUploadError(for url: String, method: String, error: Error) {
        mockUploadErrors[createKey(method: method, url: url)] = error
    }
    
    func setMockStreamResponse(for url: String, method: String, chunks: [Data]) {
        mockStreamResponses[createKey(method: method, url: url)] = chunks
    }
    
    func setMockStreamError(for url: String, method: String, error: Error) {
        mockStreamErrors[createKey(method: method, url: url)] = error
    }
    
    func clearMocks() {
        mockRequestResponses.removeAll()
        mockRequestErrors.removeAll()
        mockUploadResponses.removeAll()
        mockUploadErrors.removeAll()
        mockStreamResponses.removeAll()
        mockStreamErrors.removeAll()
        capturedRequests.removeAll()
        capturedUploads.removeAll()
        capturedStreamRequests.removeAll()
    }
}