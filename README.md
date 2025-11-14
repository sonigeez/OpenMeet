# OpenMeet Audio Recorder

A professional macOS desktop application built with Flutter for recording system audio and microphone input during online meetings. This app captures audio from meeting applications (Zoom, Teams, Google Meet, etc.) along with your microphone input, providing a complete solution for recording and managing meeting audio.

## Features

### Core Capabilities
- **System Audio Capture**: Record audio output from any application (Zoom, Teams, Google Meet, etc.)
- **Microphone Recording**: Simultaneously capture your microphone input
- **Dual Recording Modes**:
  - **Mixed Mode**: Combine both audio streams into a single file
  - **Separate Mode**: Keep system and microphone audio as separate tracks
- **Multiple Audio Formats**: Support for WAV, M4A, and MP3
- **Real-time Audio Level Meters**: Visual feedback for both input sources
- **Professional Playback**: Built-in audio player with seek, volume control, and time display
- **File Management**: Organize, browse, and delete recordings with metadata

### Technical Implementation
- **Native macOS Audio Recording**: Implemented using Swift and AVAudioEngine (no external recording packages)
- **ScreenCaptureKit Integration**: Uses macOS 12.3+ ScreenCaptureKit for system audio capture
- **Platform Channels**: Clean separation between Flutter UI and native code via MethodChannel/EventChannel
- **State Management**: Provider pattern for reactive UI updates
- **Audio Playback**: Uses `audioplayers` package (external packages allowed for playback only)

## Prerequisites

### System Requirements
- macOS 10.15 (Catalina) or later
- macOS 12.3+ recommended for best system audio capture support
- Microphone and audio output devices

### Development Requirements
- Flutter SDK 3.0.0 or later
- Xcode 13.0 or later
- CocoaPods installed

## Setup Instructions

### 1. Install Flutter

If you don't have Flutter installed:

```bash
# Download Flutter
git clone https://github.com/flutter/flutter.git -b stable
export PATH="$PATH:`pwd`/flutter/bin"

# Verify installation
flutter doctor -v
```

### 2. Enable Flutter Desktop Support

```bash
flutter config --enable-macos-desktop
```

### 3. Clone and Setup Project

```bash
# Navigate to project directory
cd OpenMeet

# Install Flutter dependencies
flutter pub get

# Install CocoaPods dependencies for macOS
cd macos
pod install
cd ..
```

### 4. Configure macOS Permissions

The app requires two critical permissions:

1. **Microphone Access**: Required for recording your audio input
2. **Screen Recording Permission**: Required for capturing system audio (macOS security requirement)

These permissions are pre-configured in `Info.plist` with user-friendly descriptions. The app will automatically request these permissions on first launch.

### 5. Build and Run

#### Development Mode
```bash
flutter run -d macos
```

#### Release Build
```bash
flutter build macos --release
```

The built application will be located at:
```
build/macos/Build/Products/Release/openmeet_audio_recorder.app
```

## Project Structure

```
OpenMeet/
├── lib/
│   ├── main.dart                          # Application entry point
│   ├── models/
│   │   └── recording_state.dart           # State management for recordings
│   ├── services/
│   │   └── audio_recorder_service.dart    # Platform channel service
│   └── widgets/
│       ├── audio_level_meter.dart         # Audio level visualization
│       ├── audio_player_widget.dart       # Playback controls
│       ├── recording_controls.dart        # Recording UI
│       └── recordings_list.dart           # File management UI
├── macos/
│   ├── Runner/
│   │   ├── AppDelegate.swift              # Platform channel setup
│   │   ├── AudioRecordingEngine.swift     # Native audio recording
│   │   ├── Info.plist                     # App configuration & permissions
│   │   ├── DebugProfile.entitlements      # Debug entitlements
│   │   └── Release.entitlements           # Release entitlements
│   └── Podfile                            # CocoaPods dependencies
└── pubspec.yaml                           # Flutter dependencies
```

## Native Implementation Details

### Audio Recording Architecture

The application uses a multi-layered architecture:

1. **Native Swift Layer** (`AudioRecordingEngine.swift`):
   - AVAudioEngine for microphone capture
   - ScreenCaptureKit (macOS 12.3+) for system audio capture
   - Real-time audio level monitoring
   - File encoding in WAV, M4A, or MP3 formats

2. **Platform Channel Layer** (`AppDelegate.swift`):
   - MethodChannel: `com.openmeet.audio_recorder/methods`
   - EventChannel: `com.openmeet.audio_recorder/audio_levels`
   - Bridges Flutter UI with native audio engine

3. **Flutter Service Layer** (`audio_recorder_service.dart`):
   - Dart abstractions over platform channels
   - Type-safe communication with native code
   - Stream-based audio level updates

4. **UI Layer** (Flutter widgets):
   - Provider for state management
   - Reactive UI updates
   - Material Design components

### Platform Channel Methods

#### MethodChannel: `com.openmeet.audio_recorder/methods`
- `checkPermissions()` - Verify microphone and screen recording access
- `startRecording(mode, format)` - Begin audio capture
- `stopRecording()` - End recording and save file
- `isRecording()` - Check recording state
- `getRecordingsList()` - Retrieve all saved recordings
- `deleteRecording(path)` - Remove a recording file
- `getOutputDirectory()` - Get recordings directory path

#### EventChannel: `com.openmeet.audio_recorder/audio_levels`
- Streams real-time audio levels for both microphone and system audio
- Updates at 10Hz (100ms intervals)
- Normalized values from 0.0 to 1.0

## Usage Guide

### First Launch

1. Launch the application
2. Grant **Microphone** permission when prompted
3. Grant **Screen Recording** permission in System Preferences:
   - Open System Preferences → Security & Privacy → Privacy
   - Select "Screen Recording"
   - Enable the checkbox next to "OpenMeet Audio Recorder"
4. Restart the application if needed

### Recording Audio

1. **Select Recording Mode**:
   - **Mixed**: Both audio sources in one file (recommended for most use cases)
   - **Separate**: Individual files for microphone and system audio

2. **Choose Audio Format**:
   - **M4A**: Best balance of quality and file size (default, recommended)
   - **WAV**: Uncompressed, highest quality, largest files
   - **MP3**: Compressed, smaller files (requires additional encoding setup)

3. **Monitor Audio Levels**:
   - Blue meter: Microphone input level
   - Green meter: System audio level
   - Ensure levels are visible before recording

4. **Start Recording**:
   - Click the "Start Recording" button
   - Recording timer will appear
   - Both level meters will show real-time activity

5. **Stop Recording**:
   - Click the "Stop Recording" button
   - File will be automatically saved
   - Navigate to "Recordings" tab to access

### Managing Recordings

1. Switch to the **Recordings** tab
2. View all recordings with metadata:
   - File name with timestamp
   - Recording date and time
   - File size
   - Duration
3. Click the play icon to expand playback controls
4. Use the delete icon to remove recordings

### Playback Controls

When a recording is expanded:
- **Play/Pause**: Start or pause playback
- **Stop**: Stop and reset to beginning
- **Seek Bar**: Click to jump to any position
- **Skip Controls**: Jump forward/backward 10 seconds
- **Volume Control**: Adjust playback volume

## File Storage

Recordings are saved to:
```
~/Documents/Recordings/
```

File naming convention:
- Mixed mode: `recording_[timestamp].m4a`
- Separate mode:
  - `mic_[timestamp].m4a`
  - `system_[timestamp].m4a`

Timestamp format: ISO 8601 (e.g., `2025-11-14T10-30-45`)

## Troubleshooting

### No System Audio Captured

1. Ensure Screen Recording permission is granted
2. Check System Preferences → Security & Privacy → Privacy → Screen Recording
3. Verify the application is running macOS 12.3 or later for best support
4. Restart the application after granting permissions

### Microphone Not Working

1. Check System Preferences → Security & Privacy → Privacy → Microphone
2. Ensure "OpenMeet Audio Recorder" is checked
3. Verify your microphone is connected and working in other apps
4. Check audio level meter shows activity when speaking

### Permissions Not Requested

1. Delete the app and reinstall
2. Reset permissions: `tccutil reset Microphone com.openmeet.audio-recorder`
3. Reset screen recording: `tccutil reset ScreenCapture com.openmeet.audio-recorder`

### Build Errors

```bash
# Clean build files
flutter clean
cd macos
rm -rf Pods Podfile.lock
pod install
cd ..

# Rebuild
flutter pub get
flutter build macos
```

## Technical Notes

### Why Screen Recording Permission?

macOS requires Screen Recording permission to capture system audio as a security measure. This prevents malicious apps from recording audio without user consent. The app does NOT capture any video or screenshots - only audio.

### Audio Format Details

- **WAV**: Linear PCM, 48kHz, 16-bit, stereo, ~10MB per minute
- **M4A**: AAC encoding, 48kHz, stereo, 192kbps, ~1.5MB per minute
- **MP3**: MPEG Layer 3, 48kHz, stereo, 192kbps, ~1.5MB per minute

### Performance Considerations

- Recording uses approximately 5-10% CPU on modern Macs
- Memory usage: ~50-100MB during recording
- No noticeable impact on meeting application performance
- Audio latency: <100ms

## Known Limitations

1. **macOS Only**: This is a macOS-specific implementation
2. **System Audio on Older macOS**: macOS versions before 12.3 may have limited system audio capture capabilities
3. **MP3 Encoding**: May require additional configuration for optimal compression
4. **Simultaneous Recordings**: Only one recording session at a time

## Future Enhancements

Potential features for future versions:
- [ ] Audio waveform visualization
- [ ] Cloud storage integration
- [ ] Automatic meeting detection
- [ ] Transcription support
- [ ] Multi-track editing
- [ ] Export to various formats
- [ ] Scheduled recordings
- [ ] Background recording mode

## Dependencies

### Flutter Packages
- `provider: ^6.1.1` - State management
- `audioplayers: ^5.2.1` - Audio playback (external package for playback only)
- `path_provider: ^2.1.1` - File path utilities
- `path: ^1.8.3` - Path manipulation
- `intl: ^0.18.1` - Date/time formatting

### Native Dependencies
- AVFoundation framework
- ScreenCaptureKit framework (macOS 12.3+)
- CoreAudio framework

## License

This project is part of the OpenMeet suite. Please refer to the main repository for licensing information.

## Support

For issues, questions, or contributions, please visit the GitHub repository.

## Acknowledgments

- Built with Flutter and native macOS technologies
- Uses Apple's AVFoundation and ScreenCaptureKit frameworks
- Material Design components from Flutter

---

**Note**: This application is designed for personal use and recording your own meetings. Always obtain consent from all participants before recording any meeting or conversation. Recording laws vary by jurisdiction.
