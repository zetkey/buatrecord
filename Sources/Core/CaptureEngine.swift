import AVFoundation
import Foundation
import OSLog
import ScreenCaptureKit
import VideoToolbox

class CaptureEngine: NSObject, @unchecked Sendable {
    private let logger = Logger(subsystem: "com.buatrecord", category: "CaptureEngine")

    private var stream: SCStream?
    private var assetWriter: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var audioInput: AVAssetWriterInput?

    private var isRecording = false
    private var isPaused = false
    private var startTime: CMTime?

    // Track cumulative pause time
    private var totalPauseDuration: CMTime = .zero
    private var pauseStartTime: CMTime?

    // Dedicated queue for sample processing to avoid stuttering
    private let sampleProcessingQueue = DispatchQueue(label: "com.buatrecord.sampleProcessing", qos: .userInteractive)

    func startCapture(configuration: SCStreamConfiguration, filter: SCContentFilter, outputURL: URL)
        async throws
    {
        // Check for Screen Recording permission
        if !CGPreflightScreenCaptureAccess() {
            CGRequestScreenCaptureAccess()
            throw NSError(
                domain: "CaptureEngine", code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Screen Recording permission is required. Please grant it in System Settings and try again."
                ])
        }

        // Setup Asset Writer
        assetWriter = try AVAssetWriter(url: outputURL, fileType: .mov)

        // Video settings
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.hevc,
            AVVideoWidthKey: configuration.width,
            AVVideoHeightKey: configuration.height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 2_000_000,  // 2 Mbps
                AVVideoProfileLevelKey: kVTProfileLevel_HEVC_Main_AutoLevel,
                AVVideoExpectedSourceFrameRateKey: 20,  // 20 FPS
                AVVideoAllowFrameReorderingKey: false,  // No reordering
                AVVideoMaxKeyFrameIntervalKey: 20,  // Keyframe interval
                AVVideoQualityKey: 0.6,  // Performance optimized
            ],
        ]

        videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        videoInput?.expectsMediaDataInRealTime = true

        if let videoInput = videoInput, assetWriter?.canAdd(videoInput) == true {
            assetWriter?.add(videoInput)
        }

        // Setup Stream
        stream = SCStream(filter: filter, configuration: configuration, delegate: self)
        try stream?.addStreamOutput(
            self, type: .screen, sampleHandlerQueue: sampleProcessingQueue)

        if configuration.capturesAudio {
        try stream?.addStreamOutput(
            self, type: .audio, sampleHandlerQueue: sampleProcessingQueue)

            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVNumberOfChannelsKey: 2,
                AVSampleRateKey: 44100,
                AVEncoderBitRateKey: 128000,  // 128 kbps
            ]
            audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            audioInput?.expectsMediaDataInRealTime = true
            if let audioInput = audioInput, assetWriter?.canAdd(audioInput) == true {
                assetWriter?.add(audioInput)
            }
        }

        assetWriter?.startWriting()
        try await stream?.startCapture()

        isRecording = true
        isPaused = false
        totalPauseDuration = .zero
        pauseStartTime = nil
        logger.info("Recording started to \(outputURL.path)")
    }

    func stopCapture() async throws {
        isRecording = false
        isPaused = false
        try await stream?.stopCapture()

        if assetWriter?.status == .writing {
            videoInput?.markAsFinished()
            audioInput?.markAsFinished()
            await assetWriter?.finishWriting()
            logger.info("Asset writer finished writing.")
        }

        // Cleanup resources
        stream = nil
        assetWriter = nil
        videoInput = nil
        audioInput = nil
        startTime = nil
        totalPauseDuration = .zero
        pauseStartTime = nil
        
        // Force cleanup
        await MainActor.run {
            // Clear any retained buffers or resources
            if let window = NSApplication.shared.windows.first(where: {
                $0.isVisible && ($0.title == "" || $0.title == "BuatRecord")
            }) {
                window.contentView?.layer?.removeAllAnimations()
            }
        }
        
        // Request cleanup notification
        Task {
            try await Task.sleep(nanoseconds: 100_000_000) // 0.1 second
            logger.info("Recording resources cleaned up successfully")
        }
    }

    func pauseCapture() {
        guard isRecording && !isPaused else { return }
        isPaused = true
        logger.info("Recording paused")
    }

    func resumeCapture() {
        guard isRecording && isPaused else { return }
        isPaused = false
        logger.info("Recording resumed")
    }

    func isFFmpegAvailable() -> Bool {
        if let path = Bundle.main.path(forResource: "ffmpeg", ofType: nil) {
            return FileManager.default.fileExists(atPath: path)
        }
        return FileManager.default.fileExists(atPath: SettingsManager.shared.ffmpegPath)
    }
}

extension CaptureEngine: SCStreamDelegate {
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        logger.error("Stream stopped with error: \(error.localizedDescription)")
    }
}

extension CaptureEngine: SCStreamOutput {
    func stream(
        _ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
        of type: SCStreamOutputType
    ) {
        guard isRecording, sampleBuffer.isValid else { return }

        let presentationTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)

        if isPaused {
            if pauseStartTime == nil {
                pauseStartTime = presentationTime
            }
            return
        }

        if let pStart = pauseStartTime {
            let pauseDuration = CMTimeSubtract(presentationTime, pStart)
            totalPauseDuration = CMTimeAdd(totalPauseDuration, pauseDuration)
            pauseStartTime = nil
        }

        let adjustedTime = CMTimeSubtract(presentationTime, totalPauseDuration)

        if startTime == nil {
            startTime = adjustedTime
            assetWriter?.startSession(atSourceTime: startTime!)
        }

        switch type {
        case .screen:
            if videoInput?.isReadyForMoreMediaData == true {
                videoInput?.append(sampleBuffer)
            } else {
                // Fallback: retry if not ready
                DispatchQueue.main.async {
                    if self.videoInput?.isReadyForMoreMediaData == true {
                        self.videoInput?.append(sampleBuffer)
                    }
                }
            }
        case .audio:
            if audioInput?.isReadyForMoreMediaData == true {
                audioInput?.append(sampleBuffer)
            }
        default: break
        }
    }
}
