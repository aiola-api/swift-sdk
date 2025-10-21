import Foundation

public enum Aiola {
    // This enum serves as a namespace for the SDK
}

public class AiolaClient {
    
    private let options: AiolaClientOptions
    private let httpClient: HTTPClientProtocol
    
    private var _stt: STTClient?
    private var _tts: TTSClient?
    private var _auth: AuthClient?
    
    public init(
        apiKey: String? = nil,
        sessionToken: String? = nil,
        baseURL: String? = nil,
        authBaseURL: String? = nil,
        workflowID: String = Configuration.defaultWorkflowID,
        timeout: TimeInterval = Configuration.defaultHTTPTimeout,
        enableLogging: Bool = false,
        logLevel: LogLevel = .error
    ) throws {
        guard apiKey != nil || sessionToken != nil else {
            throw AiolaError.validationError("Either apiKey or sessionToken must be provided")
        }
        
        if let apiKey = apiKey {
            self.options = AiolaClientOptions(
                apiKey: apiKey,
                baseURL: baseURL,
                authBaseURL: authBaseURL,
                workflowID: workflowID,
                timeout: timeout,
                enableLogging: enableLogging,
                logLevel: logLevel
            )
        } else if let sessionToken = sessionToken {
            self.options = AiolaClientOptions(
                sessionToken: sessionToken,
                baseURL: baseURL,
                authBaseURL: authBaseURL,
                workflowID: workflowID,
                timeout: timeout,
                enableLogging: enableLogging,
                logLevel: logLevel
            )
        } else {
            throw AiolaError.validationError("Either apiKey or sessionToken must be provided")
        }
        
        // Configure logger
        AiolaLogger.configure(isEnabled: options.enableLogging, logLevel: options.logLevel)
        
        self.httpClient = HTTPClient(timeout: timeout)
    }
    
    public var stt: STTClient {
        if let existing = _stt {
            return existing
        }
        
        let authClient = self.auth
        let sttClient = STTClient(
            options: options,
            authClient: authClient,
            httpClient: httpClient
        )
        _stt = sttClient
        return sttClient
    }
    
    public var tts: TTSClient {
        if let existing = _tts {
            return existing
        }
        
        let authClient = self.auth
        let ttsClient = TTSClient(
            options: options,
            authClient: authClient,
            httpClient: httpClient
        )
        _tts = ttsClient
        return ttsClient
    }
    
    public var auth: AuthClient {
        if let existing = _auth {
            return existing
        }
        
        let authClient = AuthClient(
            authBaseURL: options.authBaseURL,
            workflowID: options.workflowID,
            httpClient: httpClient
        )
        _auth = authClient
        return authClient
    }
    
    public static func getSessionToken(
        apiKey: String,
        authBaseURL: String? = nil,
        workflowID: String = Configuration.defaultWorkflowID
    ) async throws -> CreateSessionResponse {
        return try await AuthClient.createSession(
            apiKey: apiKey,
            authBaseURL: authBaseURL ?? Configuration.defaultAuthBaseURL,
            workflowID: workflowID
        )
    }
    
    public static func closeSession(
        sessionToken: String,
        authBaseURL: String? = nil
    ) async throws -> CloseSessionResponse {
        return try await AuthClient.closeSession(
            sessionToken: sessionToken,
            authBaseURL: authBaseURL ?? Configuration.defaultAuthBaseURL
        )
    }
}

@_exported import struct Foundation.TimeInterval
