import Foundation
import os.log

public enum LogLevel: String, CaseIterable, Sendable {
    case debug = "DEBUG"
    case info = "INFO" 
    case error = "ERROR"
    
    var osLogType: OSLogType {
        switch self {
        case .debug: return .debug
        case .info: return .info
        case .error: return .error
        }
    }
}

public struct AiolaClientOptions: Equatable {
    public let baseURL: String 
    public let authBaseURL: String
    public let apiKey: String?
    public let sessionToken: String?
    public let workflowID: String
    public let timeout: TimeInterval
    public let enableLogging: Bool
    public let logLevel: LogLevel

    public init(
        apiKey: String,
        baseURL: String? = nil,
        authBaseURL: String? = nil,
        workflowID: String = Configuration.defaultWorkflowID,
        timeout: TimeInterval = Configuration.defaultHTTPTimeout,
        enableLogging: Bool = false,
        logLevel: LogLevel = .error
    ) {
        self.apiKey = apiKey
        self.sessionToken = nil
        self.baseURL = baseURL ?? Configuration.defaultBaseURL
        self.authBaseURL = authBaseURL ?? Configuration.defaultAuthBaseURL
        self.workflowID = workflowID
        self.timeout = timeout
        self.enableLogging = enableLogging
        self.logLevel = logLevel
    }
    
    public init(
        sessionToken: String,
        baseURL: String? = nil,
        authBaseURL: String? = nil,
        workflowID: String = Configuration.defaultWorkflowID,
        timeout: TimeInterval = Configuration.defaultHTTPTimeout,
        enableLogging: Bool = false,
        logLevel: LogLevel = .error
    ) {
        self.apiKey = nil
        self.sessionToken = sessionToken
        self.baseURL = baseURL ?? Configuration.defaultBaseURL
        self.authBaseURL = authBaseURL ?? Configuration.defaultAuthBaseURL
        self.workflowID = workflowID
        self.timeout = timeout
        self.enableLogging = enableLogging
        self.logLevel = logLevel
    }
}

public struct TranscriptionResponse: Codable, Equatable {
    public let transcript: String
    public let rawTranscript: String
    public let segments: [Segment]
    public let metadata: TranscriptionMetadata
    
    public init(
        transcript: String,
        rawTranscript: String,
        segments: [Segment] = [],
        metadata: TranscriptionMetadata = TranscriptionMetadata()
    ) {
        self.transcript = transcript
        self.rawTranscript = rawTranscript
        self.segments = segments
        self.metadata = metadata
    }
}

public struct Segment: Codable, Equatable {
    public let start: Double
    public let end: Double
    
    public init(start: Double, end: Double) {
        self.start = start
        self.end = end
    }
}

public struct TranscriptionMetadata: Codable, Equatable {
    public let fileDuration: Double?
    public let language: String?
    public let sampleRate: Int?
    public let numChannels: Int?
    public let timestampUTC: String?
    public let segmentsCount: Int?
    public let totalSpeechDuration: Double?
    
    public init(
        fileDuration: Double? = nil,
        language: String? = nil,
        sampleRate: Int? = nil,
        numChannels: Int? = nil,
        timestampUTC: String? = nil,
        segmentsCount: Int? = nil,
        totalSpeechDuration: Double? = nil
    ) {
        self.fileDuration = fileDuration
        self.language = language
        self.sampleRate = sampleRate
        self.numChannels = numChannels
        self.timestampUTC = timestampUTC
        self.segmentsCount = segmentsCount
        self.totalSpeechDuration = totalSpeechDuration
    }
}

// Auth response types
public struct CreateSessionResponse: Codable, Equatable {
    public let sessionToken: String
    public let sessionID: String
    
    public init(sessionToken: String, sessionID: String) {
        self.sessionToken = sessionToken
        self.sessionID = sessionID
    }
}

public struct CloseSessionResponse: Codable, Equatable {
    public let status: String
    public let deletedAt: String
    
    public init(status: String, deletedAt: String) {
        self.status = status
        self.deletedAt = deletedAt
    }
}

public enum LiveEvents: String, CaseIterable {
    case transcript = "transcript"
    case translation = "translation"
    case structured = "structured"
    case connect = "connect"
    case disconnect = "disconnect"
    case error = "error"
}

public struct StreamConfig {
    public let workflowID: String?
    public let executionID: String?
    public let language: String?
    public let timeZone: String?
    public let keywords: [String: String]?
    public let vadConfig: VadConfig?
    public let tasksConfig: TasksConfig?
    
    public init(
        workflowID: String? = nil,
        executionID: String? = nil,
        language: String? = nil,
        timeZone: String? = nil,
        keywords: [String: String]? = nil,
        vadConfig: VadConfig? = nil,
        tasksConfig: TasksConfig? = nil
    ) {
        self.workflowID = workflowID
        self.executionID = executionID
        self.language = language
        self.timeZone = timeZone
        self.keywords = keywords
        self.vadConfig = vadConfig
        self.tasksConfig = tasksConfig
    }
}

public struct VadConfig: Codable, Equatable {
    public let threshold: Double?
    public let minSpeechMs: Double?
    public let minSilenceMs: Double?
    public let maxSegmentMs: Double?
    
    public init(
        threshold: Double? = nil,
        minSpeechMs: Double? = nil,
        minSilenceMs: Double? = nil,
        maxSegmentMs: Double? = nil
    ) {
        self.threshold = threshold
        self.minSpeechMs = minSpeechMs
        self.minSilenceMs = minSilenceMs
        self.maxSegmentMs = maxSegmentMs
    }
}
// MARK: - Tasks Configuration

public struct TranslationPayload: Codable, Equatable {
    public let srcLangCode: String
    public let dstLangCode: String
    
    public init(srcLangCode: String, dstLangCode: String) {
        self.srcLangCode = srcLangCode
        self.dstLangCode = dstLangCode
    }
}

public struct TasksConfig: Codable, Equatable {
    public let translation: TranslationPayload?
    
    public init(translation: TranslationPayload? = nil) {
        self.translation = translation
    }
}
