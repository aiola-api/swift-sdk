import SwiftUI
import UIKit
import Combine

struct ActivityIndicator: UIViewRepresentable {
    @Binding var isAnimating: Bool
    let style: UIActivityIndicatorView.Style
    
    func makeUIView(context: UIViewRepresentableContext<ActivityIndicator>) -> UIActivityIndicatorView {
        return UIActivityIndicatorView(style: style)
    }
    
    func updateUIView(_ uiView: UIActivityIndicatorView, context: UIViewRepresentableContext<ActivityIndicator>) {
        isAnimating ? uiView.startAnimating() : uiView.stopAnimating()
    }
}

struct ContentView: View {
    @ObservedObject private var viewModel: ContentViewModel
    @State private var showingError = false
    @State private var showingTTSConfirmation = false
    @State private var showingFileUploadConfirmation = false
    @State private var showingVoicePicker = false
    @State private var showingFilePicker = false
    
    // Color constants
    private let greenColor = Color(red: 0.020, green: 0.588, blue: 0.412)
    private let redColor = Color(red: 0.6, green: 0.2, blue: 0.2)
    
    init() {
        if SceneDelegate.sharedContentViewModel == nil {
            SceneDelegate.sharedContentViewModel = ContentViewModel()
        }
        self.viewModel = SceneDelegate.sharedContentViewModel!
    }
    
    private var buttonText: String {
        if viewModel.isLoading {
            return "Connecting..."
        } else if viewModel.isStopping {
            return "Stopping"
        } else if viewModel.isStreaming {
            return "Stop Recording"
        } else {
            return "Start Recording"
        }
    }
    
    private var buttonColor: Color {
        if viewModel.isStopping {
            return redColor
        } else if viewModel.isStreaming {
            return redColor
        } else {
            return greenColor
        }
    }
    
    private var buttonOpacity: Double {
        if viewModel.isLoading {
            return 0.6
        } else {
            return 1.0
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 20) {
                    Text("aiOla Demo")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.black)
                        .padding(.top, 20)
                        .padding(.bottom, 10)
                }
                
                // Content area
                VStack(spacing: 20) {
                    // Recording button and Upload button
                    HStack(spacing: 12) {
                        // Recording button
                        Button(action: {
                            if viewModel.isStreaming {
                                viewModel.stopStreaming()
                            } else {
                                viewModel.startStreaming()
                            }
                        }) {
                            HStack {
                                if viewModel.isLoading || viewModel.isStopping {
                                    ActivityIndicator(isAnimating: .constant(true), style: .white)
                                        .scaleEffect(0.8)
                                }
                                
                                Text(buttonText)
                                    .font(.headline)
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(buttonColor)
                            .cornerRadius(12)
                        }
                        .opacity(viewModel.isLoading ? 0.6 : 1.0)
                        
                        // Upload File button
                        Button(action: {
                            if viewModel.isStreaming || viewModel.isLoading || viewModel.isStopping {
                                showingFileUploadConfirmation = true
                            } else {
                                showingFilePicker = true
                            }
                        }) {
                            if viewModel.isTranscribingFile {
                                ActivityIndicator(isAnimating: .constant(true), style: .white)
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "arrow.up.doc")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                        }
                        .foregroundColor(.white)
                        .frame(width: 50, height: 50)
                        .background(greenColor)
                        .cornerRadius(12)
                        .disabled(viewModel.isTranscribingFile)
                        .opacity(viewModel.isTranscribingFile ? 0.6 : 1.0)
                    }
                    .disabled(viewModel.isLoading || viewModel.isStopping)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Transcript")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                            .padding(.horizontal, 20)
                        
                        ZStack(alignment: .bottomTrailing) {
                            ScrollView {
                                Text(viewModel.transcripts.isEmpty ? "Start recording or transcribe a file" : viewModel.transcripts.joined(separator: " "))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 16)
                                    .foregroundColor(viewModel.transcripts.isEmpty ? .secondary : .primary)
                            }
                            .frame(maxHeight: 300)
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color(.systemGray5), lineWidth: 1)
                            )
                            
                            // Clear button
                            if !viewModel.transcripts.isEmpty {
                                Button(action: {
                                    viewModel.transcripts = []
                                }) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.white)
                                        .frame(width: 28, height: 28)
                                        .background(Color.red)
                                        .cornerRadius(14)
                                }
                                .padding(.trailing, 8)
                                .padding(.bottom, 8)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // TTS Button and Voice Picker
                        HStack(spacing: 12) {
                            // TTS Button
                        Button(action: {
                            if viewModel.isPlayingTTS {
                                viewModel.stopTTS()
                            } else if viewModel.isStreaming || viewModel.isLoading || viewModel.isStopping {
                                showingTTSConfirmation = true
                            } else {
                                viewModel.speakTranscript()
                            }
                        }) {
                            HStack {
                                if viewModel.isTTSLoading {
                                    ActivityIndicator(isAnimating: .constant(true), style: .white)
                                        .scaleEffect(0.8)
                                } else if viewModel.isPlayingTTS {
                                    Image(systemName: "stop.fill")
                                        .font(.system(size: 16, weight: .semibold))
                                } else {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 16, weight: .semibold))
                                }
                                
                                Text(viewModel.isPlayingTTS ? "Stop Speaking" : 
                                     viewModel.isTTSLoading ? "Synthesizing" : "Speak Transcript")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(viewModel.isPlayingTTS ? redColor : greenColor)
                            .cornerRadius(12)
                        }
                        .disabled(viewModel.isTTSLoading || viewModel.transcripts.isEmpty)
                        .opacity(viewModel.transcripts.isEmpty ? 0.6 : 1.0)
                        
                            // Voice Picker Button
                            Button(action: {
                                showingVoicePicker = true
                            }) {
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 50, height: 50)
                                    .background(greenColor)
                                    .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    
                    Spacer()
                }
                .padding(.top, 20)
            }
            .background(Color(.systemGray6))
            .navigationBarHidden(true)
            .alert(isPresented: Binding<Bool>(
                get: { viewModel.errorMessage != nil || showingTTSConfirmation || showingFileUploadConfirmation },
                set: { _ in 
                    if showingTTSConfirmation {
                        showingTTSConfirmation = false
                    } else if showingFileUploadConfirmation {
                        showingFileUploadConfirmation = false
                    } else {
                        viewModel.errorMessage = nil
                    }
                }
            )) {
                if showingTTSConfirmation {
                    return Alert(
                        title: Text("Stop Recording?"),
                        message: Text("Recording is currently active. Do you want to stop recording and speak the transcript instead?"),
                        primaryButton: .destructive(Text("Stop & Speak")) {
                            viewModel.stopStreaming()
                            // Wait for stopping to actually finish
                            Task {
                                while viewModel.isStopping {
                                    try? await Task.sleep(nanoseconds: 100_000_000) // Check every 0.1 seconds
                                }
                                await MainActor.run {
                                    viewModel.speakTranscript()
                                }
                            }
                        },
                        secondaryButton: .cancel(Text("Cancel"))
                    )
                } else if showingFileUploadConfirmation {
                    return Alert(
                        title: Text("Stop Recording?"),
                        message: Text("Recording is currently active. Do you want to stop recording and transcribe a file instead?"),
                        primaryButton: .destructive(Text("Stop & Upload")) {
                            viewModel.stopStreaming()
                            // Wait for stopping to actually finish
                            Task {
                                while viewModel.isStopping {
                                    try? await Task.sleep(nanoseconds: 100_000_000) // Check every 0.1 seconds
                                }
                                await MainActor.run {
                                    showingFilePicker = true
                                }
                            }
                        },
                        secondaryButton: .cancel(Text("Cancel"))
                    )
                } else {
                    return Alert(
                        title: Text("Setup Required"),
                        message: Text(viewModel.errorMessage ?? ""),
                        dismissButton: .default(Text("OK")) {
                            viewModel.errorMessage = nil
                        }
                    )
                }
            }
            .actionSheet(isPresented: $showingVoicePicker) {
                ActionSheet(
                    title: Text("Select Voice"),
                    buttons: viewModel.availableVoices.map { voice in
                        .default(Text(voice.capitalized)) {
                            viewModel.selectedVoice = voice
                        }
                    } + [.cancel(Text("Cancel"))]
                )
            }
            .sheet(isPresented: $showingFilePicker) {
                DocumentPicker { url in
                    Task {
                        await viewModel.transcribeFile(url: url)
                    }
                }
            }
        }
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    let onFileSelected: (URL) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(documentTypes: ["public.audio"], in: .open)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: DocumentPicker
        
        init(_ parent: DocumentPicker) {
            self.parent = parent
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let selectedFileURL = urls.first else { return }
            parent.onFileSelected(selectedFileURL)
        }
    }
}

