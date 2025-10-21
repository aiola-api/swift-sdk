# iOS Microphone Streaming Example

A simple iOS app demonstrating real-time speech-to-text using the Aiola Swift SDK.

## Quick Start

1. **Open the project**:
   ```bash
   cd Examples/iOSMicStream
   open iOSMicStream.xcodeproj
   ```

2. **Set your API key**:
   - Edit `ContentViewModel.swift` and set your API key on line 10:
   ```swift
   @Published var apiKey = "your-api-key-here"
   ```

3. **Run the app**:
   - Build and run on device or simulator (⌘+R)
   - Grant microphone permission when prompted
   - Tap "Start Streaming" to begin

## What it does

- Captures audio from your device's microphone
- Streams audio to Aiola's speech-to-text API in real-time
- Displays live transcriptions as you speak

## Key Files

- `ContentView.swift` - SwiftUI interface
- `ContentViewModel.swift` - SDK integration and business logic
- `AudioRecorder.swift` - Microphone audio capture

## Requirements

- iOS 13.0+
- Microphone permission
- Aiola API key
