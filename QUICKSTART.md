# Quick Start Guide

Get up and running with OpenMeet Audio Recorder in 5 minutes.

## Prerequisites Check

Before starting, ensure you have:
- [ ] macOS 10.15 or later
- [ ] Xcode installed
- [ ] 5 GB free disk space

## Installation Steps

### 1. Install Flutter (if not already installed)

```bash
# Download Flutter
git clone https://github.com/flutter/flutter.git -b stable ~/flutter

# Add to PATH
echo 'export PATH="$PATH:$HOME/flutter/bin"' >> ~/.zshrc
source ~/.zshrc

# Verify
flutter doctor
```

### 2. Enable macOS Desktop

```bash
flutter config --enable-macos-desktop
```

### 3. Setup Project

```bash
# Navigate to project
cd OpenMeet

# Install dependencies
flutter pub get

# Install CocoaPods
cd macos && pod install && cd ..
```

### 4. Run the App

```bash
flutter run -d macos
```

## First Launch

When the app starts:

1. **Click "OK"** when asked for Microphone permission
2. **Open System Preferences** → Security & Privacy → Privacy → Screen Recording
3. **Enable** the checkbox for "openmeet_audio_recorder"
4. **Restart the app**

## Quick Test

1. Click **Start Recording**
2. Speak into your microphone
3. Play some audio (YouTube, music, etc.)
4. Watch the level meters move
5. Click **Stop Recording**
6. Go to **Recordings** tab
7. Click **Play** on your recording

## Build Release Version

```bash
flutter build macos --release
```

App location: `build/macos/Build/Products/Release/openmeet_audio_recorder.app`

## Troubleshooting

**App won't start?**
```bash
flutter clean && flutter pub get && flutter run -d macos
```

**No system audio?**
- Verify Screen Recording permission is enabled
- Running macOS 12.3+?
- Restart the app after granting permissions

**Build errors?**
```bash
cd macos
rm -rf Pods Podfile.lock
pod install
cd ..
flutter run -d macos
```

## Next Steps

- Read [README.md](README.md) for full documentation
- See [SETUP.md](SETUP.md) for detailed setup instructions
- Check the native code in `macos/Runner/AudioRecordingEngine.swift`
- Explore Flutter UI in `lib/` directory

---

**Questions?** See the full [README](README.md) or create an issue.
