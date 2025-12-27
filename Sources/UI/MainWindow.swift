import SwiftUI
import AppKit

class MainWindowController: NSWindowController {
    
    init() {
        let window = MainWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 320),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        super.init(window: window)
        
        // Configure window
        window.title = "BuatRecord"
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.center()
        
        // Set content view
        let contentView = ContentView()
            .environmentObject(RecordingManager())
        window.contentView = NSHostingView(rootView: contentView)
        
        // Set initial position
        window.setFrameAutosaveName("MainWindow")
        window.showsToolbarButton = false
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

class MainWindow: NSWindow {
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)
        
        // Enable full size content view for blur effect
        styleMask.insert(.fullSizeContentView)
        
        // Remove toolbar area for cleaner look
        titleVisibility = .hidden
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        // Additional configuration after window is loaded
        isMovableByWindowBackground = true
        backgroundColor = .clear
    }
}

struct MainWindowApp: App {
    @StateObject private var recordingManager = RecordingManager()
    private let windowController = MainWindowController()
    
    var body: some Scene {
        // Don't use WindowGroup for the main window, handle it manually
        WindowGroup("Hidden") {
            EmptyView()
                .onAppear {
                    windowController.showWindow(nil)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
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
            
            Button("Show Main Window") {
                windowController.showWindow(nil)
            }
            
            Button("Quit BuatRecord") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}