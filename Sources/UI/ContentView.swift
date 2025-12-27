import SwiftUI

struct ContentView: View {
    @EnvironmentObject var recordingManager: RecordingManager

    var body: some View {
        ZStack {
            // Full-window glassmorphic background
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .edgesIgnoringSafeArea(.all)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            VStack(spacing: 20) {
                headerView

                Divider()
                    .overlay(Color.white.opacity(0.1))

                VStack {
                    if recordingManager.isRecording {
                        recordingTimerView
                    } else {
                        idleStateView
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                ControlButtonsView()
            }
            .padding(25)
        }
        // Let content determine size
        .onAppear {
            setupWindow()
        }
    }

    private var headerView: some View {
        HStack {
            Image(systemName: "video.fill")
                .font(.system(size: 40))
                .foregroundStyle(
                    .linearGradient(
                        colors: [.blue, .purple], startPoint: .topLeading,
                        endPoint: .bottomTrailing))

            VStack(alignment: .leading) {
                Text("BuatRecord")
                    .font(.title)
                    .fontWeight(.bold)
                Text("Native macOS Screen Recorder")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: {
                WindowManager.shared.showSettings()
            }) {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
    }

    private var idleStateView: some View {
        VStack(spacing: 15) {
            VStack(spacing: 10) {
                Text("Ready to record")
                    .font(.headline)
                Text("Select your source and hit record")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Divider().frame(width: 50)

            Toggle(isOn: $recordingManager.capturesAudio) {
                HStack {
                    Image(
                        systemName: recordingManager.capturesAudio
                            ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    Text("Capture System Audio")
                }
            }
            .toggleStyle(.checkbox)
            .disabled(recordingManager.isRecording)
        }
    }

    private var recordingTimerView: some View {
        VStack(spacing: 12) {
            Text(formatDuration(recordingManager.duration))
                .font(.system(size: 48, weight: .bold, design: .monospaced))
                .contentTransition(.numericText())

            HStack {
                Circle()
                    .fill(.red)
                    .frame(width: 10, height: 10)
                    .opacity(recordingManager.isRecording ? 1 : 0)
                    .animation(
                        .easeInOut(duration: 0.5).repeatForever(),
                        value: recordingManager.isRecording)
                Text("Recording...")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func setupWindow() {
        DispatchQueue.main.async {
            if let window = NSApplication.shared.windows.first(where: {
                $0.isVisible && ($0.title == "" || $0.title == "BuatRecord")
            }) {
                window.isMovableByWindowBackground = true
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
                window.backgroundColor = NSColor.clear
                window.hasShadow = true
                window.isOpaque = false
                window.styleMask.insert(.fullSizeContentView)
                window.contentView?.wantsLayer = true
                // Ensure transparent background
                window.contentView?.layer?.backgroundColor = NSColor.clear.cgColor
            }
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

struct ControlButtonsView: View {
    @EnvironmentObject var recordingManager: RecordingManager

    var body: some View {
        HStack(spacing: 20) {
            Button(action: {
                if recordingManager.isRecording {
                    recordingManager.stopRecording()
                } else {
                    recordingManager.startRecording()
                }
            }) {
                HStack {
                    Image(
                        systemName: recordingManager.isRecording
                            ? "stop.fill" : "record.circle.fill")
                    Text(recordingManager.isRecording ? "Stop" : "Record")
                }
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background {
                    if recordingManager.isRecording {
                        Color.red
                    } else {
                        Color.blue
                    }
                }
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.bottom)
    }
}

#Preview {
    ContentView()
        .environmentObject(RecordingManager())
}
