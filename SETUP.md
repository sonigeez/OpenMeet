# OpenMeet Audio Recorder - Detailed Setup Guide

This guide provides step-by-step instructions for setting up the development environment and building the OpenMeet Audio Recorder application.

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Flutter Installation](#flutter-installation)
3. [Project Setup](#project-setup)
4. [Building the Application](#building-the-application)
5. [Troubleshooting](#troubleshooting)
6. [Development Tips](#development-tips)

## Prerequisites

### Operating System
- **macOS 10.15 (Catalina) or later** - Required
- **macOS 12.3 (Monterey) or later** - Recommended for full ScreenCaptureKit support

### Required Software
1. **Xcode 13.0 or later**
   - Download from Mac App Store
   - After installation, run:
     ```bash
     sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
     sudo xcodebuild -runFirstLaunch
     ```

2. **CocoaPods**
   - Install via Homebrew:
     ```bash
     brew install cocoapods
     ```
   - Or via Ruby gems:
     ```bash
     sudo gem install cocoapods
     ```

3. **Git**
   - Usually pre-installed on macOS
   - Verify: `git --version`

## Flutter Installation

### Option 1: Download Flutter SDK

1. Download the latest stable Flutter SDK:
   ```bash
   cd ~/Development  # or your preferred location
   git clone https://github.com/flutter/flutter.git -b stable
   ```

2. Add Flutter to your PATH:
   ```bash
   export PATH="$PATH:$HOME/Development/flutter/bin"
   ```

3. Make it permanent by adding to your shell profile:
   ```bash
   # For zsh (default on macOS Catalina+)
   echo 'export PATH="$PATH:$HOME/Development/flutter/bin"' >> ~/.zshrc
   source ~/.zshrc

   # For bash
   echo 'export PATH="$PATH:$HOME/Development/flutter/bin"' >> ~/.bash_profile
   source ~/.bash_profile
   ```

### Option 2: Using Homebrew (Alternative)

```bash
brew install --cask flutter
```

### Verify Flutter Installation

```bash
flutter doctor -v
```

This command checks your environment and displays a report. You should see:
- ✓ Flutter (Channel stable, version X.X.X)
- ✓ Xcode - develop for iOS and macOS
- ✓ VS Code or other editor

### Enable macOS Desktop Support

```bash
flutter config --enable-macos-desktop
```

Verify:
```bash
flutter devices
```

You should see "macOS" in the list of available devices.

## Project Setup

### 1. Navigate to Project Directory

```bash
cd /path/to/OpenMeet
```

### 2. Install Flutter Dependencies

```bash
flutter pub get
```

This will download all Dart packages specified in `pubspec.yaml`:
- provider (state management)
- audioplayers (playback)
- path_provider (file paths)
- intl (formatting)

### 3. Install macOS Native Dependencies

```bash
cd macos
pod install
cd ..
```

This installs CocoaPods dependencies and sets up the native Swift integration.

### 4. Verify Project Structure

Ensure all files are present:

```bash
tree -L 2 -I 'build|.dart_tool'
```

You should see:
```
OpenMeet/
├── README.md
├── SETUP.md
├── pubspec.yaml
├── analysis_options.yaml
├── lib/
│   ├── main.dart
│   ├── models/
│   ├── services/
│   └── widgets/
└── macos/
    ├── Runner/
    ├── Podfile
    └── Podfile.lock
```

## Building the Application

### Development Build (Debug Mode)

Run directly from command line:
```bash
flutter run -d macos
```

Or with hot reload enabled:
```bash
flutter run -d macos --hot
```

### Release Build

Create an optimized production build:
```bash
flutter build macos --release
```

The built application will be located at:
```
build/macos/Build/Products/Release/openmeet_audio_recorder.app
```

### Running the Built App

```bash
open build/macos/Build/Products/Release/openmeet_audio_recorder.app
```

### Creating a Distributable Package

1. Build release version:
   ```bash
   flutter build macos --release
   ```

2. Create a ZIP archive:
   ```bash
   cd build/macos/Build/Products/Release
   zip -r OpenMeetAudioRecorder.zip openmeet_audio_recorder.app
   ```

3. The ZIP file can be distributed to other macOS users

## First Run Configuration

### 1. Launch the Application

When you first launch the app, it will request permissions.

### 2. Grant Microphone Permission

- A system dialog will appear
- Click "OK" to grant microphone access

### 3. Grant Screen Recording Permission

This is required for system audio capture:

1. Open **System Preferences** → **Security & Privacy** → **Privacy**
2. Select **Screen Recording** from the left sidebar
3. Click the lock icon to make changes (enter your password)
4. Check the box next to **openmeet_audio_recorder**
5. Restart the application

### 4. Verify Permissions

In the app:
- You should see "Ready to record" status
- Audio level meters should be visible
- No permission warnings should appear

## Troubleshooting

### Issue: Flutter command not found

**Solution:**
```bash
# Verify Flutter is in PATH
echo $PATH

# Add Flutter to PATH
export PATH="$PATH:$HOME/Development/flutter/bin"
```

### Issue: CocoaPods installation fails

**Solution:**
```bash
# Update CocoaPods
sudo gem install cocoapods

# Clean and reinstall
cd macos
rm -rf Pods Podfile.lock
pod repo update
pod install
cd ..
```

### Issue: Xcode build errors

**Solution:**
```bash
# Clean Flutter build cache
flutter clean

# Update Flutter
flutter upgrade

# Rebuild
flutter pub get
cd macos
pod install
cd ..
flutter build macos
```

### Issue: Permission dialogs don't appear

**Solution:**
```bash
# Reset permissions (requires password)
tccutil reset Microphone
tccutil reset ScreenCapture

# Delete and rebuild the app
flutter clean
flutter run -d macos
```

### Issue: No system audio captured

**Checklist:**
1. ✓ Running macOS 12.3 or later?
2. ✓ Screen Recording permission granted?
3. ✓ Application restarted after granting permission?
4. ✓ Audio is playing in another app (to test capture)?

**Solution:**
```bash
# Verify permission
sqlite3 ~/Library/Application\ Support/com.apple.TCC/TCC.db \
  "SELECT service, client, allowed FROM access"

# Look for entries with client='com.openmeet.audio-recorder'
```

### Issue: Build takes very long

**Solution:**
```bash
# Use release mode for faster builds
flutter build macos --release

# Or use debug mode with web renderer
flutter run -d macos --debug
```

## Development Tips

### Using VS Code

1. Install Flutter extension:
   - Open VS Code
   - Press Cmd+Shift+X
   - Search for "Flutter"
   - Install the official Flutter extension

2. Open project:
   ```bash
   code .
   ```

3. Run with debugger:
   - Press F5
   - Or use "Run → Start Debugging"

### Using Android Studio

1. Open Android Studio
2. Open the OpenMeet directory
3. Wait for Gradle sync to complete
4. Select "macOS (desktop)" from device dropdown
5. Click Run button

### Hot Reload During Development

While app is running:
- Press `r` in terminal for hot reload
- Press `R` for hot restart
- Press `q` to quit

### Viewing Logs

```bash
# Run with verbose logging
flutter run -d macos -v

# View only app logs
flutter logs
```

### Debugging Native Code

1. Open `macos/Runner.xcworkspace` in Xcode
2. Set breakpoints in Swift files
3. Run from Xcode with debugger attached
4. Or use `lldb` from command line

### Code Formatting

```bash
# Format all Dart files
dart format .

# Analyze code
flutter analyze
```

### Running Tests

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage
```

## Platform Channel Debugging

### Testing Method Calls

Add debug prints in `AppDelegate.swift`:
```swift
print("DEBUG: Method called: \(call.method)")
print("DEBUG: Arguments: \(call.arguments ?? "none")")
```

### Testing Event Streams

Monitor audio level updates in console:
```swift
print("DEBUG: Mic level: \(micLevel), System level: \(systemLevel)")
```

### Flutter Side Debugging

Add debug prints in Dart:
```dart
print('Calling native method: startRecording');
print('Arguments: mode=$mode, format=$format');
```

## Build Configurations

### Debug Build
- Faster compilation
- Includes debugging symbols
- Larger binary size
- Hot reload enabled

### Release Build
- Optimized for performance
- Smaller binary size
- No debugging symbols
- Faster execution

### Profile Build
- Performance profiling enabled
- Optimized like release
- Some debugging capabilities

```bash
flutter build macos --profile
```

## Environment Variables

Useful environment variables:

```bash
# Enable verbose logging
export FLUTTER_VERBOSE=true

# Show performance overlay
export FLUTTER_PERFORMANCE_OVERLAY=true

# Use specific Flutter channel
export FLUTTER_CHANNEL=stable
```

## Next Steps

After successful setup:

1. Read the [README.md](README.md) for usage instructions
2. Test recording functionality
3. Test playback functionality
4. Explore the codebase in `lib/` directory
5. Review native implementation in `macos/Runner/`

## Support Resources

- **Flutter Documentation**: https://docs.flutter.dev
- **macOS Development**: https://developer.apple.com/macos
- **Platform Channels**: https://docs.flutter.dev/development/platform-integration/platform-channels
- **AVFoundation**: https://developer.apple.com/av-foundation
- **ScreenCaptureKit**: https://developer.apple.com/documentation/screencapturekit

## Common Commands Reference

```bash
# Check Flutter installation
flutter doctor -v

# Get dependencies
flutter pub get

# Run in debug mode
flutter run -d macos

# Build release
flutter build macos --release

# Clean build
flutter clean

# Update Flutter
flutter upgrade

# Analyze code
flutter analyze

# Format code
dart format .

# Run tests
flutter test
```

---

**Need Help?** Check the main [README.md](README.md) or create an issue on GitHub.
