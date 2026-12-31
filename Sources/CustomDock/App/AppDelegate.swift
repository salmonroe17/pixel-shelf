import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var coordinator: DockCoordinator?

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator = DockCoordinator()
    }
}
