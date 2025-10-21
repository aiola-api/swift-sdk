import Foundation
import Combine
import Aiola
import AVFoundation

class ContentViewModel: ObservableObject {
    @Published var isStreaming = false
    @Published var isLoading = false
    @Published var isStopping = false
    @Published var transcripts: [String] = []
    @Published var apiKey = "" // Hardcoded - edit this with your API key
    @Published var errorMessage: String? = nil
    @Published var isPlayingTTS = false
    @Published var isTTSLoading = false
    @Published var isTranscribingFile = false
    @Published var selectedVoice = "tara" {
        didSet {
            // Clear cache when voice changes to ensure new voice is used
            cachedAudioData = nil
            cachedTranscript = ""
        }
    }
    
    let availableVoices = ["tara", "zoe", "zac", "dan", "jess", "leo", "mia", "julia", "leah"]
    
    private var audioRecorder = AudioRecorder()
    private var streamingTask: Task<Void, Never>?
    private var audioPlayer: AVAudioPlayer?
    private var aiolaClient: AiolaClient?
    private var cachedAudioData: Data?
    private var cachedTranscript: String = ""
    private var audioPlayerDelegate: AudioPlayerDelegate?
    
    
    func startStreaming() {
        errorMessage = nil
        
        // Stop any playing TTS when starting STT
        stopTTS()
        
        guard !apiKey.isEmpty else {
            errorMessage = "⚠️ API Key Required\n\nPlease edit ContentViewModel.swift and set your API key."
            return
        }
        
        guard audioRecorder.hasPermission else {
            errorMessage = "🎤 Microphone Permission Required\n\nPlease enable microphone access in Settings"
            return
        }
        
        DispatchQueue.main.async {
            self.isLoading = true
        }
        
        streamingTask = Task {
            do {
                let sessionResponse = try await AiolaClient.getSessionToken(
                    apiKey: self.apiKey
                )
                
                let client = try AiolaClient(
                    sessionToken: sessionResponse.sessionToken
                )
                
                // Store client for TTS usage
                self.aiolaClient = client
                
                let keywords = ["Aiola": "Aiola"]
                
                let streamConfig = StreamConfig(keywords: keywords)
                let connection = try await client.stt.stream(config: streamConfig)
                
                connection.on(.connect) { _ in
                }
                
                connection.on(.transcript) { data in
                    DispatchQueue.main.async {
                        if let dataArray = data as? [Any],
                           let firstItem = dataArray.first,
                           let transcriptDict = firstItem as? [String: Any],
                           let text = transcriptDict["transcript"] as? String {
                            self.transcripts.append(text)
                        }
                    }
                }
                
                connection.on(.error) { error in
                    DispatchQueue.main.async {
                        self.errorMessage = "Connection Error: \(error)"
                    }
                }
                
                try await connection.connect()
                
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.isStreaming = true
                }
                
                self.audioRecorder.onAudioData = { audioData in
                    connection.send(audioData)
                }
                
                self.audioRecorder.startRecording()
                
                while !Task.isCancelled {
                    try await Task.sleep(nanoseconds: 100_000_000)
                }
                
            } catch is CancellationError {
                self.audioRecorder.stopRecording()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.isStreaming = false
                    self.isStopping = false
                }
            } catch {
                self.audioRecorder.stopRecording()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.isStreaming = false
                    self.isStopping = false
                    self.errorMessage = "Streaming Error: \(error.localizedDescription)"
                }
            }
        }
    }
    
    func stopStreaming() {
        DispatchQueue.main.async {
            self.isStopping = true
        }
        streamingTask?.cancel()
        streamingTask = nil
    }
    
    func speakTranscript() {
        let fullTranscript = transcripts.joined(separator: " ")
        
        guard !fullTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "No transcript available to speak"
            return
        }
        
        // Check if we have cached audio for this transcript
        if let cachedAudio = cachedAudioData, cachedTranscript == fullTranscript {
            // Use cached audio
            Task {
                try await playAudioData(cachedAudio)
            }
            return
        }
        
        guard let client = aiolaClient else {
            errorMessage = "Please start streaming first to initialize the client"
            return
        }
        
        DispatchQueue.main.async {
            self.isTTSLoading = true
        }
        
        Task {
            do {
                // Use TTS to synthesize the transcript
                let audioData = try await client.tts.synthesize(
                    text: fullTranscript,
                    voice: self.selectedVoice,
                    language: "en" // English
                )
                
                // Cache the audio data and transcript
                self.cachedAudioData = audioData
                self.cachedTranscript = fullTranscript
                
                // Play the audio
                try await playAudioData(audioData)
                
            } catch {
                DispatchQueue.main.async {
                    self.isTTSLoading = false
                    self.errorMessage = "TTS Error: \(error.localizedDescription)"
                }
            }
        }
    }
    
    private func playAudioData(_ audioData: Data) async throws {
        return try await withCheckedThrowingContinuation { continuation in
            do {
                let audioPlayer = try AVAudioPlayer(data: audioData)
                self.audioPlayer = audioPlayer
                
                self.audioPlayerDelegate = AudioPlayerDelegate { [weak self] in
                    DispatchQueue.main.async {
                        self?.isPlayingTTS = false
                        self?.isTTSLoading = false
                    }
                }
                audioPlayer.delegate = self.audioPlayerDelegate
                
                // Prepare the audio player before updating UI state
                audioPlayer.prepareToPlay()
                
                // Update UI state and start playing
                DispatchQueue.main.async {
                    self.isPlayingTTS = true
                    self.isTTSLoading = false
                }
                
                audioPlayer.play()
                continuation.resume()
                
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    func stopTTS() {
        audioPlayer?.stop()
        audioPlayer = nil
        DispatchQueue.main.async {
            self.isPlayingTTS = false
            self.isTTSLoading = false
        }
    }
    
    func transcribeFile(url: URL) async {
        errorMessage = nil
        
        // Stop any playing TTS when starting file transcription
        stopTTS()
        
        guard !apiKey.isEmpty else {
            errorMessage = "⚠️ API Key Required\n\nPlease edit ContentViewModel.swift and set your API key."
            return
        }
        
        DispatchQueue.main.async {
            self.isTranscribingFile = true
        }
        
        Task {
            do {
                // Ensure access to the file
                guard url.startAccessingSecurityScopedResource() else {
                    DispatchQueue.main.async {
                        self.isTranscribingFile = false
                        self.errorMessage = "Failed to access the selected file"
                    }
                    return
                }
                defer { url.stopAccessingSecurityScopedResource() }
                
                // Read file data
                let fileData = try Data(contentsOf: url)
                let fileName = url.lastPathComponent
                
                // Initialize client if needed
                if aiolaClient == nil {
                    let sessionResponse = try await AiolaClient.getSessionToken(
                        apiKey: apiKey
                    )
                    aiolaClient = try AiolaClient(
                        sessionToken: sessionResponse.sessionToken
                    )
                }
                
                guard let client = aiolaClient else {
                    DispatchQueue.main.async {
                        self.isTranscribingFile = false
                        self.errorMessage = "Failed to initialize client"
                    }
                    return
                }
                
                // Transcribe the file
                let response = try await client.stt.transcribeFile(
                    fileData: fileData,
                    fileName: fileName,
                    language: "en"
                )
                
                // Replace transcripts with file transcription
                DispatchQueue.main.async {
                    self.transcripts = [response.transcript]
                    self.isTranscribingFile = false
                }
                
            } catch {
                DispatchQueue.main.async {
                    self.isTranscribingFile = false
                    self.errorMessage = "File Transcription Error: \(error.localizedDescription)"
                }
            }
        }
    }
    
}

// Helper class for audio player delegate
class AudioPlayerDelegate: NSObject, AVAudioPlayerDelegate {
    private let completion: () -> Void
    
    init(completion: @escaping () -> Void) {
        self.completion = completion
    }
    
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        completion()
    }
}
