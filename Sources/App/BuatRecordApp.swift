import SwiftUI

@main
struct BuatRecordApp: App {
    @StateObject private var recordingManager = RecordingManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .navigationTitle("BuatRecord")
                .environmentObject(recordingManager)
                .frame(minWidth: 400, maxWidth: 400, minHeight: 320, maxHeight: 320)  // Fixed size
                .fixedSize(horizontal: true, vertical: true)  // Disable resizing
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)  // Lock to content size
        .commands {
            CommandGroup(replacing: .newItem) {}  // Remove "New Window"
        }

        MenuBarExtra(
            "BuatRecord",
            systemImage: recordingManager.isRecording ? "record.circle.fill" : "record.circle"
        ) {
            Button(recordingManager.isRecording ? "Stop Recording" : "Start Recording") {
                if recordingManager.isRecording {
                    recordingManager.stopRecording()
                } else {
                    recordingManager.startRecording()
                }
            }
            .keyboardShortcut("R", modifiers: [.command, .shift])

            Divider()

            Button("Quit BuatRecord") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
