import Foundation
import Alamofire

internal protocol HTTPClientProtocol: Sendable {
    func request(
        url: String,
        method: String,
        headers: [String: String],
        body: [String: Any]?
    ) async throws -> [String: Any]
    
    func requestBinary(
        url: String,
        method: String,
        headers: [String: String],
        body: [String: Any]?
    ) async throws -> Data
    
    func requestBinaryStream(
        url: String,
        method: String,
        headers: [String: String],
        body: [String: Any]?
    ) async throws -> [Data]
    
    func uploadMultipart(
        url: String,
        method: String,
        headers: [String: String],
        formData: [String: Any],
        fileData: Data,
        fileName: String,
        mimeType: String
    ) async throws -> [String: Any]
}

internal final class HTTPClient: HTTPClientProtocol {
    private let timeout: TimeInterval
    private let defaultHeaders: [String: String]
    
    internal init(
        timeout: TimeInterval = Configuration.defaultHTTPTimeout,
        defaultHeaders: [String: String] = Configuration.defaultHeaders
    ) {
        self.timeout = timeout
        self.defaultHeaders = defaultHeaders
    }
    
    private func buildURLRequest(url: String, method: String, headers: [String: String], body: [String: Any]?) throws -> URLRequest {
        guard let url = URL(string: url) else {
            throw AiolaError.validationError("Invalid URL: \(url)")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = timeout
        
        for (key, value) in defaultHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        
        if let body = body {
            let jsonData = try JSONSerialization.data(withJSONObject: body)
            request.httpBody = jsonData
        }
        
        return request
    }
    
    private func performRequest(
        url: String,
        method: String,
        headers: [String: String] = [:],
        body: [String: Any]? = nil
    ) async throws -> (Data, HTTPURLResponse) {
        
        let request = try buildURLRequest(url: url, method: method, headers: headers, body: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AiolaError.connectionError("Invalid HTTP response")
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw AiolaError.fromResponse(httpResponse, data: data)
        }
        
        return (data, httpResponse)
    }
    
    internal func request(
        url: String,
        method: String,
        headers: [String: String] = [:],
        body: [String: Any]? = nil
    ) async throws -> [String: Any] {
        
        let (data, httpResponse) = try await performRequest(url: url, method: method, headers: headers, body: body)
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AiolaError.serverError("Invalid JSON response", httpResponse.statusCode)
        }
        
        return json
    }
    
    internal func requestBinary(
        url: String,
        method: String,
        headers: [String: String] = [:],
        body: [String: Any]? = nil
    ) async throws -> Data {
        
        let (data, _) = try await performRequest(url: url, method: method, headers: headers, body: body)
        return data
    }
    
    internal func requestBinaryStream(
        url: String,
        method: String,
        headers: [String: String] = [:],
        body: [String: Any]? = nil
    ) async throws -> [Data] {
        
        let request = try buildURLRequest(url: url, method: method, headers: headers, body: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AiolaError.connectionError("Invalid HTTP response")
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw AiolaError.fromResponse(httpResponse, data: data)
        }
        
        // Split data into chunks of 1024 bytes
        var chunks: [Data] = []
        let chunkSize = 1024
        var offset = 0
        
        while offset < data.count {
            let endIndex = min(offset + chunkSize, data.count)
            let chunk = data.subdata(in: offset..<endIndex)
            chunks.append(chunk)
            offset = endIndex
        }
        
        return chunks
    }
    
    internal func uploadMultipart(
        url: String,
        method: String = "POST",
        headers: [String: String] = [:],
        formData: [String: Any],
        fileData: Data,
        fileName: String,
        mimeType: String = "application/octet-stream"
    ) async throws -> [String: Any] {
        
        var alamofireHeaders = HTTPHeaders()
        for (key, value) in defaultHeaders {
            alamofireHeaders.add(name: key, value: value)
        }
        for (key, value) in headers {
            alamofireHeaders.add(name: key, value: value)
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.upload(
                multipartFormData: { multipartFormData in
                    for (key, value) in formData {
                        if let stringValue = value as? String {
                            multipartFormData.append(Data(stringValue.utf8), withName: key)
                        } else if let dataValue = value as? Data {
                            multipartFormData.append(dataValue, withName: key)
                        }
                    }
                    
                    multipartFormData.append(fileData, withName: "file", fileName: fileName, mimeType: mimeType)
                },
                to: url,
                method: HTTPMethod(rawValue: method.uppercased()),
                headers: alamofireHeaders
            )
            .responseData { response in
                switch response.result {
                case .success(let data):
                    do {
                        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                            continuation.resume(throwing: AiolaError.serverError("Invalid JSON response", response.response?.statusCode ?? 400))
                            return
                        }
                        continuation.resume(returning: json)
                    } catch {
                        continuation.resume(throwing: AiolaError.serverError("JSON parsing error: \(error.localizedDescription)", response.response?.statusCode ?? 400))
                    }
                case .failure(let error):
                    if response.response?.statusCode != nil {
                        continuation.resume(throwing: AiolaError.fromResponse(response.response!, data: response.data))
                    } else {
                        continuation.resume(throwing: AiolaError.connectionError("Network error: \(error.localizedDescription)"))
                    }
                }
            }
        }
    }
}