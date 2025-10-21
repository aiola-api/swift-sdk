import os.log
import Foundation

public class AiolaLogger {
    private static let logger = OSLog(subsystem: "com.aiola.sdk", category: "AiolaSDK")
    private static let lock = NSLock()
    private static nonisolated(unsafe) var _isEnabled: Bool = false
    private static nonisolated(unsafe) var _logLevel: LogLevel = .error
    
    public static func configure(isEnabled: Bool, logLevel: LogLevel) {
        lock.lock()
        defer { lock.unlock() }
        _isEnabled = isEnabled
        _logLevel = logLevel
    }
    
    public static func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.debug, message: message, file: file, function: function, line: line)
    }
    
    public static func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.info, message: message, file: file, function: function, line: line)
    }
    
    public static func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.error, message: message, file: file, function: function, line: line)
    }
    
    private static func log(_ level: LogLevel, message: String, file: String, function: String, line: Int) {
        lock.lock()
        let isEnabled = _isEnabled
        let logLevel = _logLevel
        lock.unlock()
        
        guard isEnabled && shouldLog(level, currentLevel: logLevel) else { return }
        
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let logMessage = "[\(level.rawValue)] \(fileName):\(line) \(function) - \(message)"
        
        os_log("%{public}@", log: logger, type: level.osLogType, logMessage)
    }
    
    private static func shouldLog(_ level: LogLevel, currentLevel: LogLevel) -> Bool {
        switch currentLevel {
        case .debug: return true
        case .info: return level == .info || level == .error
        case .error: return level == .error
        }
    }
}
