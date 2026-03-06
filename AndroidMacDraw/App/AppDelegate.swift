import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    var mainWindow: NSWindow!
    var canvasViewController: CanvasViewController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create main window
        let screenFrame = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let windowRect = NSRect(
            x: screenFrame.origin.x + 50,
            y: screenFrame.origin.y + 50,
            width: screenFrame.width - 100,
            height: screenFrame.height - 100
        )

        mainWindow = NSWindow(
            contentRect: windowRect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        mainWindow.title = "AndroidMac Draw"
        mainWindow.minSize = NSSize(width: 800, height: 600)

        canvasViewController = CanvasViewController()
        mainWindow.contentViewController = canvasViewController

        mainWindow.makeKeyAndOrderFront(nil)
        mainWindow.center()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
