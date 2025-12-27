import Foundation

class SettingsManager: ObservableObject {
    static let shared = SettingsManager()

    @Published var ffmpegPath: String {
        didSet {
            UserDefaults.standard.set(ffmpegPath, forKey: "ffmpegPath")
        }
    }

    @Published var gifskiPath: String {
        didSet {
            UserDefaults.standard.set(gifskiPath, forKey: "gifskiPath")
        }
    }

    @Published var outputFolderPath: String {
        didSet {
            UserDefaults.standard.set(outputFolderPath, forKey: "outputFolderPath")
        }
    }

    @Published var useHardwareAcceleration: Bool {
        didSet {
            UserDefaults.standard.set(useHardwareAcceleration, forKey: "useHardwareAcceleration")
        }
    }

    init() {
        self.ffmpegPath =
            UserDefaults.standard.string(forKey: "ffmpegPath") ?? "/usr/local/bin/ffmpeg"
        self.gifskiPath =
            UserDefaults.standard.string(forKey: "gifskiPath") ?? "/usr/local/bin/gifski"

        let defaultDownloads =
            FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first?.path
            ?? "/tmp"
        self.outputFolderPath =
            UserDefaults.standard.string(forKey: "outputFolderPath") ?? defaultDownloads
            
        self.useHardwareAcceleration = UserDefaults.standard.bool(forKey: "useHardwareAcceleration")
    }
}
