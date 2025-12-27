import AVFoundation
import Combine
import Foundation
import OSLog
import ScreenCaptureKit

class RecordingManager: ObservableObject {
    private let logger = Logger(subsystem: "com.buatrecord", category: "RecordingManager")
    @Published var isRecording: Bool = false
    @Published var isPaused: Bool = false
    @Published var duration: TimeInterval = 0
    @Published var availableDisplays: [SCDisplay] = []
    @Published var lastRecordingURL: URL? = nil
    @Published var capturesAudio: Bool = true

    private let engine = CaptureEngine()
    private var timer: AnyCancellable?

    init() {
        Task {
            await fetchContent()
        }
    }

    func fetchContent() async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(
                false, onScreenWindowsOnly: true)
            await MainActor.run {
                self.availableDisplays = content.displays
            }
        } catch {
            logger.error("Error fetching content: \(error)")
        }
    }

    func startRecording() {
        Task {
            do {
                if !ExportManager().isFFmpegAvailable() {
                    logger.error("FFmpeg not found - please install FFmpeg and set the path in Settings")
                    await MainActor.run {
                        WindowManager.shared.showSettings()
                    }
                    return
                }

                guard let display = availableDisplays.first else {
                    logger.error("No displays found")
                    return
                }

                let filter = SCContentFilter(display: display, excludingWindows: [])
                let config = SCStreamConfiguration()
                config.width = Int(display.width)
                config.height = Int(display.height)
                config.minimumFrameInterval = CMTime(value: 1, timescale: 20)  // 20 FPS
                config.queueDepth = 12  // Frame buffer
                config.capturesAudio = capturesAudio
                config.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange  // YUV format
                config.scalesToFit = false  // Native resolution

                let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(
                    "recording_\(Date().timeIntervalSince1970).mov")

                self.lastRecordingURL = tempURL

                try await engine.startCapture(
                    configuration: config, filter: filter, outputURL: tempURL)

                await MainActor.run {
                    self.isRecording = true
                    self.isPaused = false
                    self.duration = 0
                    self.startTimer()
                    WindowManager.shared.hideMainWindow()
                    WindowManager.shared.showFloatingControls(recordingManager: self)
                }
                logger.info("Recording started at \(tempURL)")
            } catch {
                logger.error("Failed to start recording: \(error)")
                await MainActor.run {
                    self.isRecording = false
                    WindowManager.shared.showMainWindow()
                }
            }
        }
    }

    func stopRecording() {
        Task {
            do {
                try await engine.stopCapture()
                await MainActor.run {
                    self.isRecording = false
                    self.isPaused = false
                    self.stopTimer()
                    WindowManager.shared.hideFloatingControls()
                    if let url = self.lastRecordingURL {
                        if FileManager.default.fileExists(atPath: url.path) {
                            WindowManager.shared.showExportPreview(url: url)
                        } else {
                            WindowManager.shared.showMainWindow()
                        }
                    } else {
                        WindowManager.shared.showMainWindow()
                    }
                }
            } catch {
                logger.error("Failed to stop recording: \(error)")
                await MainActor.run {
                    WindowManager.shared.showMainWindow()
                }
            }
        }
    }

    func pauseRecording() {
        engine.pauseCapture()
        isPaused = true
    }

    func resumeRecording() {
        engine.resumeCapture()
        isPaused = false
    }

    private func startTimer() {
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self, !self.isPaused else { return }
                self.duration += 1
            }
    }

    private func stopTimer() {
        timer?.cancel()
        timer = nil
    }
}
