import Foundation

internal enum JWTUtilities {
    
    private static let expirationBuffer: TimeInterval = 5 * 60 // 5 minutes
    
    internal static func isTokenValid(_ token: String) -> Bool {
        do {
            let payload = try parsePayload(token)
            guard let exp = payload["exp"] as? TimeInterval else {
                return false
            }
            
            let currentTime = Date().timeIntervalSince1970
            return exp > (currentTime + expirationBuffer)
        } catch {
            return false
        }
    }
    
    internal static func parsePayload(_ token: String) throws -> [String: Any] {
        let parts = token.components(separatedBy: ".")
        guard parts.count == 3 else {
            throw AiolaError.validationError("Invalid JWT format")
        }
        
        let payloadPart = parts[1]
        let paddedPayload = payloadPart.padding(
            toLength: ((payloadPart.count + 3) / 4) * 4,
            withPad: "=",
            startingAt: 0
        )
        
        guard let data = Data(base64Encoded: paddedPayload, options: .ignoreUnknownCharacters),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AiolaError.validationError("Failed to parse JWT payload")
        }
        
        return json
    }
}
