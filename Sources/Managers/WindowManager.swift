import AppKit
import SwiftUI

class WindowManager {
    static let shared = WindowManager()

    private var floatingPanel: NSPanel?
    private var mainWindow: NSWindow? {
        NSApplication.shared.windows.first(where: { $0.title == "BuatRecord" })
    }

    func showFloatingControls(recordingManager: RecordingManager) {
        let contentView = FloatingControlsView()
            .environmentObject(recordingManager)

        let hostingView = NSHostingView(rootView: contentView)

        // Calculate initial fitting size
        let fittingSize = hostingView.fittingSize

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: fittingSize),
            styleMask: [.borderless, .nonactivatingPanel, .hudWindow],
            backing: .buffered,
            defer: false
        )

        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.backgroundColor = NSColor.clear
        panel.hasShadow = false
        panel.contentView = hostingView

        // Ensure the panel can grow/shrink with the hosting view
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        if let screen = NSScreen.main {
            let x = (screen.frame.width - fittingSize.width) / 2
            let y = CGFloat(100)
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }

        panel.makeKeyAndOrderFront(nil)
        self.floatingPanel = panel
    }

    func hideFloatingControls() {
        floatingPanel?.orderOut(nil)
        floatingPanel = nil
    }

    func hideMainWindow() {
        mainWindow?.orderOut(nil)
    }

    func showMainWindow() {
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showExportPreview(url: URL) {
        let contentView = ExportPreviewView(videoURL: url)
        let hostingView = NSHostingView(rootView: contentView)

        // Calculate fitting size for content
        let fittingSize = hostingView.fittingSize

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: fittingSize),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        window.center()
        window.title = "Export Recording"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.contentView = hostingView
        window.isReleasedWhenClosed = false

        // Ensure content fits properly
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func showSettings() {
        let contentView = SettingsView()
        let hostingView = NSHostingView(rootView: contentView)

        // Calculate fitting size for content
        let fittingSize = hostingView.fittingSize

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: fittingSize),
            styleMask: [.titled, .closable, .fullSizeContentView],  // Removed .resizable
            backing: .buffered,
            defer: false
        )

        window.center()
        window.title = "Settings"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.contentView = hostingView
        window.isReleasedWhenClosed = false

        // Ensure content fits properly
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}
