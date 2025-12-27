# BuatRecord

Native macOS screen recording application using ScreenCaptureKit and FFmpeg.

## Features

- **Screen Recording**: Uses ScreenCaptureKit for efficient capture
- **Audio Capture**: Optional system audio recording
- **Export Formats**: MP4 (H.264) and GIF with optimization
- **Hardware Acceleration**: Optional hardware-accelerated encoding for faster exports
- **Modern UI**: Glassmorphic SwiftUI interface
- **Universal Binary**: Supports Intel and Apple Silicon Macs

## Project Structure

- `Sources/App`: Application entry point and Menu Bar logic
- `Sources/Core`: Core recording engine using ScreenCaptureKit and AVFoundation
- `Sources/Managers`: State management for recording, windows, and exports
- `Sources/UI`: SwiftUI views for the main interface, floating controls, and previews
- `Sources/Utils`: Utility functions and helpers

## Requirements

- **macOS 14.0+**
- **FFmpeg**: Required for video export functionality
  - Must be installed separately by user
  - Install via Homebrew: `brew install ffmpeg`
  - Or download from: https://ffmpeg.org/download.html
  - Set the path in Settings if not at `/usr/local/bin/ffmpeg`
- **Gifski**: Optional for enhanced GIF quality
  - Must be installed separately by user for GIF exports
  - Install via Homebrew: `brew install gifski`
  - Or download from: https://gif.ski/
  - Set the path in Settings if not at `/usr/local/bin/gifski`

## Building the App

To build a **Universal Binary**:

```bash
swift build -c release --arch arm64 --arch x86_64
```

Or open the project in Xcode and ensure the build architecture is set to "Standard Architectures (Apple Silicon, Intel)".

## Installation & Setup

### Important: External Dependencies Required

BuatRecord requires FFmpeg and Gifski to be installed separately on your system. These are not bundled with the app.

### Quick Start with Homebrew

```bash
# Install FFmpeg (required for video export)
brew install ffmpeg

# Install Gifski (optional, for better GIF quality)
brew install gifski
```

### Manual Installation

1. Download FFmpeg from https://ffmpeg.org/download.html
2. Download Gifski from https://gif.ski/
3. Extract and place binaries in `/usr/local/bin/` or any location
4. Open BuatRecord and set the paths in Settings if not using default locations

### After Installing Dependencies

1. Launch BuatRecord
2. Go to Settings and verify FFmpeg and Gifski paths are detected correctly
3. If paths are incorrect, update them in Settings > Advanced
4. Start recording!

---

BuatRecord
