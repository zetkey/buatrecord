import AVKit
import OSLog
import SwiftUI

struct ExportPreviewView: View {
    private let logger = Logger(subsystem: "com.buatrecord", category: "ExportPreview")
    let videoURL: URL
    @StateObject private var exportManager = ExportManager()
    @State private var isExporting = false
    @State private var exportProgress: Double = 0
    @State private var exportFormat: ExportManager.ExportFormat = .mp4
    @State private var errorMessage: String? = nil
    @State private var outputFolder: String = SettingsManager.shared.outputFolderPath
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Recording Finished")
                    .font(.title2)
                    .fontWeight(.bold)

                PlayerView(player: AVPlayer(url: videoURL))
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)

                VStack(alignment: .leading, spacing: 10) {
                    Picker("Export Format", selection: exportFormatBinding) {
                        Text("MP4 (Software)").tag(ExportManager.ExportFormat.mp4)
                        Text("MP4 (HEVC / Hardware)").tag(ExportManager.ExportFormat.mp4hevc)
                        Text("GIF (High Quality / Gifski)").tag(ExportManager.ExportFormat.gif)
                    }
                    .pickerStyle(.segmented)
                    .disabled(isExporting)

                    HStack {
                        Image(systemName: "folder.fill")
                            .foregroundStyle(.secondary)
                        Text("Save to: \(URL(fileURLWithPath: outputFolder).lastPathComponent)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Spacer()

                        Button("Change...") {
                            selectOutputFolder()
                        }
                        .buttonStyle(.plain)
                        .font(.caption)
                        .foregroundStyle(.blue)
                    }
                    .padding(.horizontal, 5)
                }

                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                if isExporting {
                    ProgressView("Optimizing...", value: exportProgress, total: 1.0)
                        .progressViewStyle(.linear)
                }

                Divider()
                    .overlay(Color.white.opacity(0.1))

                HStack(spacing: 15) {
                    Button("Discard") {
                        dismiss()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)

                    Spacer()

                    Button(action: startExport) {
                        Text(isExporting ? "Exporting..." : "Export & Save")
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .cornerRadius(8)
                            .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                    }
                    .buttonStyle(.plain)
                    .disabled(isExporting)
                }
            }
            .padding(25)
        }
        .frame(width: 450, height: 450)
    }

    private var exportFormatBinding: Binding<ExportManager.ExportFormat> {
        Binding(
            get: { self.exportFormat },
            set: { self.exportFormat = $0 }
        )
    }

    private func selectOutputFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Choose Export Destination"

        if panel.runModal() == .OK {
            if let path = panel.url?.path {
                self.outputFolder = path
            }
        }
    }

    func startExport() {
        isExporting = true
        exportProgress = 0.5

        let destinationFolder = URL(fileURLWithPath: outputFolder)
        let outputExtension = exportFormat == .mp4 ? "mp4" : "gif"
        let outputURL = destinationFolder.appendingPathComponent(
            "BuatRecord_\(Int(Date().timeIntervalSince1970)).\(outputExtension)")

        exportManager.export(inputURL: videoURL, outputURL: outputURL, format: exportFormat) {
            result in
            DispatchQueue.main.async {
                isExporting = false
                switch result {
                case .success(let url):
                    logger.info("Exported to \(url)")
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                    dismiss()
                case .failure(let error):
                    logger.error("Export failed: \(error)")
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
}
