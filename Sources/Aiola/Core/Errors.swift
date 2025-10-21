import Foundation

public enum AiolaError: Error, LocalizedError, Equatable {
    case invalidCredentials
    case networkError(String)
    case serverError(String, Int)
    case validationError(String)
    case connectionError(String)
    case streamingError(String)
    case fileError(String)
    case rateLimitError
    case authenticationError(String)
    
    public var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Invalid credentials"
        case .networkError(let message):
            return "Network error: \(message)"
        case .serverError(let message, let status):
            return "Server error (\(status)): \(message)"
        case .validationError(let field):
            return "Validation failed for: \(field)"
        case .connectionError(let message):
            return "Connection error: \(message)"
        case .streamingError(let message):
            return "Streaming error: \(message)"
        case .fileError(let message):
            return "File error: \(message)"
        case .rateLimitError:
            return "Rate limit exceeded"
        case .authenticationError(let message):
            return "Authentication error: \(message)"
        }
    }
    
    public static func fromResponse(_ response: HTTPURLResponse, data: Data?) -> AiolaError {
        var message = "Request failed with status \(response.statusCode)"
        
        if let data = data {
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    let errorPayload = json["error"] as? [String: Any] ?? json
                    message = errorPayload["message"] as? String ?? message
                }
            } catch {
                if let text = String(data: data, encoding: .utf8), !text.isEmpty {
                    message = text
                }
            }
        }
        
        switch response.statusCode {
        case 401:
            return .authenticationError(message)
        case 429:
            return .rateLimitError
        case 500...599:
            return .serverError(message, response.statusCode)
        default:
            return .serverError(message, response.statusCode)
        }
    }
}
