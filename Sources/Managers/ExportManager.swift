import Foundation
import OSLog
import AppKit

class ExportManager: ObservableObject {
    private let logger = Logger(subsystem: "com.buatrecord", category: "ExportManager")
    
    // MARK: - Helper Methods
    
    private func getFFmpegPath() -> String {
        // Try to find ffmpeg in Resources first
        let bundle = Bundle.main
        if let ffmpegURL = bundle.url(forResource: "ffmpeg", withExtension: "") {
            return ffmpegURL.path
        }
        
        // Fallback to common locations
        let pathsToTry = [
            "Resources/ffmpeg",
            "./Resources/ffmpeg",
            "../Resources/ffmpeg",
            "ffmpeg",
            "/usr/local/bin/ffmpeg",
            "/usr/bin/ffmpeg",
            "/opt/homebrew/bin/ffmpeg",
        ]
        
        for path in pathsToTry {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        return SettingsManager.shared.ffmpegPath
    }
    
    private func getGifskiPath() -> String {
        // Try to find gifski in Resources first
        let bundle = Bundle.main
        if let gifskiURL = bundle.url(forResource: "gifski", withExtension: "") {
            return gifskiURL.path
        }
        
        // Fallback to common locations
        let pathsToTry = [
            "Resources/gifski",
            "./Resources/gifski",
            "../Resources/gifski",
            "gifski",
            "/usr/local/bin/gifski",
            "/usr/bin/gifski",
            "/opt/homebrew/bin/gifski"
        ]
        
        for path in pathsToTry {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        return SettingsManager.shared.gifskiPath
    }

    enum ExportFormat {
        case mp4
        case mp4hevc
        case gif
    }

    func isFFmpegAvailable() -> Bool {
        let ffmpegPath = getFFmpegPath()
        return FileManager.default.fileExists(atPath: ffmpegPath)
    }

    func isGifskiAvailable() -> Bool {
        let gifskiPath = getGifskiPath()
        return FileManager.default.fileExists(atPath: gifskiPath)
    }

    func export(
        inputURL: URL, outputURL: URL, format: ExportFormat,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let ffmpegPath = getFFmpegPath()
        
        guard FileManager.default.fileExists(atPath: ffmpegPath) else {
            completion(
                .failure(
                    NSError(
                        domain: "FFmpegError", code: 404,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "FFmpeg binary not found. Please check your settings."
                        ])))
            return
        }

        let gifskiPath = getGifskiPath()
        if format == .gif && FileManager.default.fileExists(atPath: gifskiPath) {
            exportWithGifski(
                ffmpegPath: ffmpegPath, gifskiPath: gifskiPath, inputURL: inputURL,
                outputURL: outputURL, completion: completion)
        } else {
            exportWithFFmpeg(
                ffmpegPath: ffmpegPath, inputURL: inputURL, outputURL: outputURL, format: format,
                completion: completion)
        }
    }

    private func exportWithFFmpeg(
        ffmpegPath: String, inputURL: URL, outputURL: URL, format: ExportFormat,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        var arguments: [String] = ["-i", inputURL.path]

        switch format {
        case .mp4:
            arguments.append(contentsOf: [
                "-c:v", "libx264",  // Software encoder
                "-profile:v", "high",
                "-preset", "slow",  // Better compression
                "-crf", "20",  // Better quality factor
                "-pix_fmt", "yuv420p",  // Compatibility
                "-movflags", "+faststart",
                "-c:a", "aac",
                "-b:a", "128k",
                "-ar", "44100",
                "-y", outputURL.path,
            ])
        case .mp4hevc:
            arguments.append(contentsOf: [
                "-c:v", "libx265",  // HEVC encoder
                "-preset", "slow",
                "-crf", "28",
                "-pix_fmt", "yuv420p",
                "-movflags", "+faststart",
                "-c:a", "aac",
                "-b:a", "128k",
                "-ar", "44100",
                "-y", outputURL.path,
            ])
        case .gif:
            // Simple GIF conversion
            arguments.append(contentsOf: [
                "-vf", "fps=30,scale=1280:-1:flags=lanczos",  // Scale to 1280px width
                "-f", "gif",
                "-loop", "0",  // Loop forever
                "-y", outputURL.path
            ])
        }

        runProcess(
            executablePath: ffmpegPath, arguments: arguments, outputURL: outputURL,
            completion: completion)
    }

    private func exportWithGifski(
        ffmpegPath: String, gifskiPath: String, inputURL: URL, outputURL: URL,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        // Create a process that pipes ffmpeg output to gifski
        let ffmpegArguments = [
            "-i", inputURL.path,
            "-vf", "fps=30",  // Extract frames at 30fps
            "-f", "image2pipe",  // Output as pipe
            "-c:v", "png"  // Encode as PNG
        ]
        
        let gifskiArguments = [
            "-o", outputURL.path,
            "--quality", "80",  // Quality (0-100)
            "--width", "1280",  // Width
            "--fps", "30",  // Frame rate
            "-"  // Read from stdin
        ]
        
        runPipedProcess(
            ffmpegPath: ffmpegPath, ffmpegArguments: ffmpegArguments,
            gifskiPath: gifskiPath, gifskiArguments: gifskiArguments,
            outputURL: outputURL, completion: completion)
    }

    private func runProcess(
        executablePath: String, arguments: [String], outputURL: URL,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let errorPipe = Pipe()
        process.standardError = errorPipe
        process.standardOutput = Pipe() // We don't need stdout but pipe is required

        // Log command for debugging
        logger.info("Running: \(executablePath) \(arguments.joined(separator: " "))")

        process.terminationHandler = { [weak self] process in
            if process.terminationStatus == 0 {
                self?.logger.info("Export successful: \(outputURL.path)")
                completion(.success(outputURL))
            } else {
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                let errorOutput = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                
                self?.logger.error("Process error (\(executablePath)): \(errorOutput)")
                
                completion(
                    .failure(
                        NSError(
                            domain: "ExportError", 
                            code: Int(process.terminationStatus),
                            userInfo: [NSLocalizedDescriptionKey: errorOutput])))
            }
        }

        do {
            try process.run()
        } catch {
            logger.error("Failed to start process: \(error.localizedDescription)")
            completion(.failure(error))
        }
    }
    
    private func runPipedProcess(
        ffmpegPath: String, ffmpegArguments: [String],
        gifskiPath: String, gifskiArguments: [String],
        outputURL: URL, completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let ffmpegProcess = Process()
        ffmpegProcess.executableURL = URL(fileURLWithPath: ffmpegPath)
        ffmpegProcess.arguments = ffmpegArguments
        
        let gifskiProcess = Process()
        gifskiProcess.executableURL = URL(fileURLWithPath: gifskiPath)
        gifskiProcess.arguments = gifskiArguments
        
        // Create pipe to connect ffmpeg output to gifski input
        let pipe = Pipe()
        ffmpegProcess.standardOutput = pipe
        ffmpegProcess.standardError = Pipe()
        
        gifskiProcess.standardInput = pipe
        gifskiProcess.standardError = Pipe()
        
        let errorPipe = Pipe()
        ffmpegProcess.standardError = errorPipe
        
        let gifskiErrorPipe = Pipe()
        gifskiProcess.standardError = gifskiErrorPipe
        
        // Log commands for debugging
        logger.info("Running FFmpeg: \(ffmpegPath) \(ffmpegArguments.joined(separator: " "))")
        logger.info("Running Gifski: \(gifskiPath) \(gifskiArguments.joined(separator: " "))")
        
        ffmpegProcess.terminationHandler = { process in
            if process.terminationStatus != 0 {
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                let errorOutput = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                self.logger.error("FFmpeg error: \(errorOutput)")
                completion(.failure(NSError(domain: "FFmpegError", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: errorOutput])))
            }
        }
        
        gifskiProcess.terminationHandler = { process in
            if process.terminationStatus == 0 {
                self.logger.info("Gifski export successful: \(outputURL.path)")
                completion(.success(outputURL))
            } else {
                let errorData = gifskiErrorPipe.fileHandleForReading.readDataToEndOfFile()
                let errorOutput = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                self.logger.error("Gifski error: \(errorOutput)")
                completion(.failure(NSError(domain: "GifskiError", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: errorOutput])))
            }
        }
        
        do {
            try ffmpegProcess.run()
            try gifskiProcess.run()
        } catch {
            logger.error("Failed to start piped processes: \(error.localizedDescription)")
            completion(.failure(error))
        }
    }
}
