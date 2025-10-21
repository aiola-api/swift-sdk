import Foundation
import AVFoundation

class AudioRecorder: NSObject, ObservableObject {
    private var audioEngine = AVAudioEngine()
    private var audioFormat: AVAudioFormat!
    
    @Published var isRecording = false
    @Published var hasPermission = false
    
    var onAudioData: ((Data) -> Void)?
    
    override init() {
        super.init()
        setupAudioFormat()
        requestMicrophonePermission()
    }
    
    private func setupAudioFormat() {
        audioFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000,
            channels: 1,
            interleaved: false
        )
    }
    
    private func requestMicrophonePermission() {
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                self?.hasPermission = granted
            }
        }
    }
    
    func startRecording() {
        guard hasPermission else {
            return
        }
        
        guard !isRecording else { return }
        
        do {
            // Configure audio session
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            
            // Get input node
            let inputNode = audioEngine.inputNode
            
            let inputFormat = inputNode.outputFormat(forBus: 0)
            
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { [weak self] buffer, _ in
                self?.processAudioBuffer(buffer, inputFormat: inputFormat)
            }
            
            audioEngine.prepare()
            try audioEngine.start()
            
            DispatchQueue.main.async {
                self.isRecording = true
            }
            
        } catch {
        }
    }
    
    func stopRecording() {
        guard isRecording else { return }
        
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
        }
        
        DispatchQueue.main.async {
            self.isRecording = false
        }
    }
    
    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer, inputFormat: AVAudioFormat) {
        guard let converter = AVAudioConverter(from: inputFormat, to: audioFormat) else {
            return
        }
        
        let outputFrameCapacity = AVAudioFrameCount(Double(buffer.frameLength) * audioFormat.sampleRate / inputFormat.sampleRate)
        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: outputFrameCapacity) else {
            return
        }
        
        var error: NSError?
        let status = converter.convert(to: outputBuffer, error: &error) { _, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }
        
        guard status != .error, error == nil else {
            return
        }
        
        guard let channelData = outputBuffer.int16ChannelData?[0] else { return }
        let frameCount = Int(outputBuffer.frameLength)
        let audioData = Data(bytes: channelData, count: frameCount * MemoryLayout<Int16>.size)
        
        DispatchQueue.main.async {
            self.onAudioData?(audioData)
        }
    }
}
