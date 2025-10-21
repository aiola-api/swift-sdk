import XCTest
@testable import Aiola

final class LoggerTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        AiolaLogger.configure(isEnabled: false, logLevel: .error)
    }
    
    override func tearDown() {
        super.tearDown()
        AiolaLogger.configure(isEnabled: false, logLevel: .error)
    }
    
    func testLoggerDoesntCrash() {
        AiolaLogger.configure(isEnabled: true, logLevel: .debug)
        
        AiolaLogger.debug("Debug message")
        AiolaLogger.info("Info message")
        AiolaLogger.error("Error message")
    }
    
    func testConcurrentLogging() {
        AiolaLogger.configure(isEnabled: true, logLevel: .debug)
        
        DispatchQueue.concurrentPerform(iterations: 10) { i in
            AiolaLogger.debug("Concurrent message \(i)")
        }
    }
}
