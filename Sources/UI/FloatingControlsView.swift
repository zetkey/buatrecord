import SwiftUI
import NotificationCenter

struct FloatingControlsView: View {
    @EnvironmentObject var recordingManager: RecordingManager

    var body: some View {
        HStack(spacing: 12) {
            // Pause/Resume
            Button(action: {
                if recordingManager.isPaused {
                    recordingManager.resumeRecording()
                } else {
                    recordingManager.pauseRecording()
                }
            }) {
                Image(
                    systemName: recordingManager.isPaused ? "play.circle.fill" : "pause.circle.fill"
                )
                .font(.system(size: 24))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)

            // Stop
            Button(action: {
                recordingManager.stopRecording()
            }) {
                Image(systemName: "stop.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)

            Divider()
                .frame(height: 16)
                .overlay(Color.white.opacity(0.3))

            // Timer
            HStack(spacing: 4) {
                if recordingManager.isPaused {
                    Text("PAUSED")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.orange)
                }

                Text(formatDuration(recordingManager.duration))
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .frame(minWidth: 50)  // Consistent width
            }
            .padding(.trailing, 4)

            // Visualizer
            if !recordingManager.isPaused {
                VisualizerMock()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.2), radius: 15, x: 0, y: 8)
        }
        .overlay {
            Capsule()
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        }
        // Flexible layout
        .fixedSize()
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}

struct VisualizerMock: View {
    @State private var animating = false

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<4) { i in
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.blue)
                    .frame(width: 2, height: animating ? CGFloat.random(in: 4...14) : 8)
                    .animation(
                        .easeInOut(duration: 0.25).repeatForever().delay(Double(i) * 0.05),
                        value: animating)
            }
        }
        .onAppear { animating = true }
    }
}

#Preview {
    FloatingControlsView()
        .environmentObject(RecordingManager())
        .padding()
        .background(Color.gray)
}
