import Foundation
import SocketIO

public class StreamConnection: @unchecked Sendable {
    // MARK: - Constants
    private static let connectionTimeoutSeconds: TimeInterval = 25.0
    
    // MARK: - Properties
    private let config: StreamConfig
    private let url: String
    private let headers: [String: String]
    private let socketioPath: String
    private let namespace: String
    private let connectionParams: [String: String]
    private var socketManager: SocketManager?
    private var socket: SocketIOClient?
    private var eventHandlers: [LiveEvents: [(Any) -> Void]] = [:]
    
    internal init(
        config: StreamConfig, 
        url: String, 
        headers: [String: String],
        socketioPath: String,
        namespace: String,
        connectionParams: [String: String] = [:]
    ) {
        self.config = config
        self.url = url
        self.headers = headers
        self.socketioPath = socketioPath
        self.namespace = namespace
        self.connectionParams = connectionParams
        
        let socketURL = URL(string: url)!
        
        socketManager = SocketManager(socketURL: socketURL, config: [
            .log(true),
            .compress,
            .path(socketioPath),
            .forceWebsockets(true),
            .extraHeaders(headers),
            .connectParams(connectionParams)
        ])
        
        socket = socketManager?.socket(forNamespace: namespace)
        
        setupEventHandlers()
    }
    
    public func connect() async throws {
        AiolaLogger.debug("Attempting to connect to streaming service")
        // Just call connect and wait for the connect event (like Python SDK with wait=True)
        socket?.connect()
        
        try await withCheckedThrowingContinuation { continuation in
            var hasResumed = false
            let resumeOnce: (Result<Void, Error>) -> Void = { result in
                guard !hasResumed else { return }
                hasResumed = true
                switch result {
                case .success:
                    AiolaLogger.info("Socket.IO connection successful")
                    continuation.resume()
                case .failure(let error):
                    AiolaLogger.error("Socket.IO connection failed: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
            
            let timeout = DispatchTime.now() + .seconds(Int(Self.connectionTimeoutSeconds))
            
            socket?.on("connect") { data, _ in
                AiolaLogger.debug("Socket.IO connected (connect event)")
                resumeOnce(.success(()))
            }
            
            socket?.on(clientEvent: .error) { data, _ in
                AiolaLogger.error("Socket.IO error event received")
                resumeOnce(.failure(AiolaError.connectionError("Failed to connect to streaming service")))
            }
            
            DispatchQueue.global().asyncAfter(deadline: timeout) {
                guard !hasResumed else { return }  // Don't disconnect if already connected
                AiolaLogger.error("Socket.IO connection timeout after \(Int(Self.connectionTimeoutSeconds)) seconds")
                self.socket?.disconnect()  // Cancel the connection attempt
                resumeOnce(.failure(AiolaError.connectionError("Connection timeout")))
            }
        }
    }
    
    public func disconnect() {
        socket?.disconnect()
        socket = nil
        socketManager = nil
    }
    
    public func on(_ event: LiveEvents, handler: @escaping (Any) -> Void) {
        if eventHandlers[event] == nil {
            eventHandlers[event] = []
        }
        eventHandlers[event]?.append(handler)
    }
    
    public var isConnected: Bool {
        return socket?.status == .connected
    }
    
    public func send(_ audioData: Data) {
        guard isConnected else {
            AiolaLogger.error("Cannot send audio data: not connected")
            return
        }
        
        socket?.emit("binary_data", audioData)
        AiolaLogger.debug("Sent \(audioData.count) bytes of audio data")
    }
    
    public func setKeywords(_ keywords: [String: String]) {
        guard isConnected else {
            AiolaLogger.error("Cannot set keywords: not connected")
            return
        }
        
        socket?.emit("set_keywords", keywords)
        AiolaLogger.debug("Updated keywords: \(keywords.count) keyword(s) set")
    }
    
    private func setupEventHandlers() {
        socket?.on("connect") { [weak self] data, _ in
            self?.eventHandlers[.connect]?.forEach { handler in
                handler(data)
            }
        }
        
        socket?.on("transcript") { [weak self] data, _ in
            self?.eventHandlers[.transcript]?.forEach { handler in
                handler(data)
            }
        }
        
        socket?.on("translation") { [weak self] data, _ in
            self?.eventHandlers[.translation]?.forEach { handler in
                handler(data)
            }
        }
        
        socket?.on("structured") { [weak self] data, _ in
            self?.eventHandlers[.structured]?.forEach { handler in
                handler(data)
            }
        }
        
        socket?.on("error") { [weak self] data, _ in
            self?.eventHandlers[.error]?.forEach { handler in
                handler(data)
            }
        }
    }
}
        