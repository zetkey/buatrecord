import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings = SettingsManager.shared
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .ignoresSafeArea()

            VStack(spacing: 25) {
                header

                Divider()
                    .overlay(Color.white.opacity(0.1))

                ScrollView {
                    VStack(spacing: 20) {
                        // FFmpeg Path Section
                        SettingsSection(title: "FFmpeg Binary Path", icon: "terminal.fill") {
                            HStack {
                                TextField("Path to ffmpeg", text: $settings.ffmpegPath)
                                    .textFieldStyle(.roundedBorder)

                                Button("Browse...") {
                                    selectPath(for: .ffmpeg)
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        // Gifski Path Section
                        SettingsSection(title: "Gifski Binary Path", icon: "photo.fill") {
                            HStack {
                                TextField("Path to gifski", text: $settings.gifskiPath)
                                    .textFieldStyle(.roundedBorder)

                                Button("Browse...") {
                                    selectPath(for: .gifski)
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        // Output Folder Section
                        SettingsSection(title: "Output Folder", icon: "folder.fill") {
                            HStack {
                                TextField("Path to output folder", text: $settings.outputFolderPath)
                                    .textFieldStyle(.roundedBorder)

                                Button("Browse...") {
                                    selectPath(for: .folder)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                footer
            }
            .padding(25)
        }
        .frame(width: 550, height: 450)
    }

    private var header: some View {
        HStack {
            Image(systemName: "gearshape.fill")
                .font(.title)
                .foregroundStyle(.blue)
            Text("Settings")
                .font(.title2)
                .fontWeight(.bold)
            Spacer()
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Done") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    enum PathType {
        case ffmpeg
        case gifski
        case folder
    }

    private func selectPath(for type: PathType) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = type != .folder
        panel.canChooseDirectories = type == .folder
        panel.allowsMultipleSelection = false
        panel.message = "Select path"

        if panel.runModal() == .OK {
            if let path = panel.url?.path {
                switch type {
                case .ffmpeg: settings.ffmpegPath = path
                case .gifski: settings.gifskiPath = path
                case .folder: settings.outputFolderPath = path
                }
            }
        }
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    let icon: String
    let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.headline)
            }

            content()
                .padding(.leading, 24)
        }
        .padding()
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}

#Preview {
    SettingsView()
}
