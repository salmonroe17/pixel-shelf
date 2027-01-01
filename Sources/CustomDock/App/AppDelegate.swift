import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var coordinator: DockCoordinator?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Without this the app's alerts show the system's blank placeholder.
        NSApp.applicationIconImage = AppIcon.image
        coordinator = DockCoordinator()
    }
}
