import Foundation

public class AuthClient {
    
    private let authBaseURL: String
    private let workflowID: String
    private let httpClient: HTTPClientProtocol
    
    private var sessionToken: String? 
    private var sessionID: String?
    
    internal init(
        authBaseURL: String,
        workflowID: String,
        httpClient: HTTPClientProtocol
    ) {
        self.authBaseURL = authBaseURL
        self.workflowID = workflowID
        self.httpClient = httpClient
    }

    internal func getSessionToken(sessionToken: String?, apiKey: String?) async throws -> String {
        if let sessionToken = sessionToken {
            if JWTUtilities.isTokenValid(sessionToken) {
                AiolaLogger.debug("Using provided session token")
                self.sessionToken = sessionToken
                return sessionToken
            } else {
                AiolaLogger.debug("Provided session token is invalid, clearing session")
                clearSession()
            }
        }
        
        if let cachedToken = self.sessionToken {
            if JWTUtilities.isTokenValid(cachedToken) {
                AiolaLogger.debug("Using cached session token")
                return cachedToken
            } else {
                AiolaLogger.debug("Cached session token is invalid, clearing session")
                clearSession()
            }
        }
        
        if let apiKey = apiKey {
            AiolaLogger.info("Creating new session with API key")
            let response = try await Self.createSession(
                apiKey: apiKey,
                authBaseURL: authBaseURL,
                workflowID: workflowID,
                httpClient: httpClient
            )
            
            self.sessionToken = response.sessionToken
            self.sessionID = response.sessionID
            
            AiolaLogger.info("Session created successfully")
            return response.sessionToken
        }
        
        AiolaLogger.error("No valid credentials provided")
        throw AiolaError.validationError(
            "No valid credentials provided. Please provide either apiKey or sessionToken. " +
            "You can create a sessionToken using AuthClient.createSession(apiKey:authBaseURL:workflowID:)."
        )
    }
    
    internal static func closeSession(sessionToken: String, authBaseURL: String) async throws -> CloseSessionResponse {
        guard !sessionToken.isEmpty else {
            throw AiolaError.validationError("Session token is required to close session")
        }
        
        let authURL = authBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let httpClient = HTTPClient()
        
        let response = try await httpClient.request(
            url: "\(authURL)/voip-auth/session",
            method: "DELETE",
            headers: [
                "Authorization": "Bearer \(sessionToken)"
            ],
            body: nil
        )
        
        guard let status = response["status"] as? String,
              let deletedAt = response["deletedAt"] as? String else {
            throw AiolaError.serverError("Invalid close session response format", 400)
        }
        
        return CloseSessionResponse(status: status, deletedAt: deletedAt)
    }
    
    internal static func createSession(
        apiKey: String,
        authBaseURL: String,
        workflowID: String
    ) async throws -> CreateSessionResponse {
        let httpClient = HTTPClient()
        return try await createSession(
            apiKey: apiKey,
            authBaseURL: authBaseURL,
            workflowID: workflowID,
            httpClient: httpClient
        )
    }
    
    private static func createSession(
        apiKey: String,
        authBaseURL: String,
        workflowID: String,
        httpClient: HTTPClientProtocol
    ) async throws -> CreateSessionResponse {
        
        guard !apiKey.isEmpty else {
            throw AiolaError.validationError("API key is required to generate session token")
        }
        
        let authURL = authBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        
        let tokenResponse = try await httpClient.request(
            url: "\(authURL)/voip-auth/apiKey2Token",
            method: "POST",
            headers: ["Authorization": "Bearer \(apiKey)"],
            body: nil
        )
        
        guard let context = tokenResponse["context"] as? [String: Any],
              let token = context["token"] as? String else {
            throw AiolaError.serverError("Invalid token response", 400)
        }
        
        let sessionResponse = try await httpClient.request(
            url: "\(authURL)/voip-auth/session",
            method: "POST",
            headers: [
                "Authorization": "Bearer \(token)",
                "Content-Type": "application/json"
            ],
            body: ["workflow_id": workflowID]
        )
        
        guard let sessionToken = sessionResponse["jwt"] as? String,
              let sessionID = sessionResponse["sessionId"] as? String else {
            throw AiolaError.serverError("Invalid session response format", 400)
        }
        
        return CreateSessionResponse(sessionToken: sessionToken, sessionID: sessionID)
    }
    
    internal func clearSession() {
        sessionToken = nil
        sessionID = nil
    }
}
