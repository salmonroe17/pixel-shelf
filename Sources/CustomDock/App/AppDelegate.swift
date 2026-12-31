import AppKit
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate, DockActions {
    private var store: ConfigStore!
    private var running: RunningApps!
    private var model: DockModel!
    private var controllers: [DockPanelController] = []
    private var menuBar: MenuBarController!
    private var tracker: MouseTracker?
    private var bag = Set<AnyCancellable>()
    private var debugSignal: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = ConfigStore()
        running = RunningApps()
        model = DockModel(store: store, running: running)
        menuBar = MenuBarController()
        menuBar.onReload = { [weak self] in self?.reloadConfig() }

        rebuildPanels()
        tracker = MouseTracker { [weak self] point in
            self?.controllers.forEach { $0.pointerMoved(point) }
        }

        // The windows are resized after the tiles or settings change.
        model.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.controllers.forEach { $0.reposition() } }
            .store(in: &bag)
        signal(SIGUSR1, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
        source.setEventHandler { [weak self] in
            guard let self else { return }
            Snapshot.live(controllers: self.controllers, model: self.model, dir: self.store.dir.appendingPathComponent("debug"))
        }
        source.resume()
        debugSignal = source
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in self?.rebuildPanels() }
    }

    private func rebuildPanels() {
        controllers.forEach { $0.close() }
        controllers = []
        guard let main = NSScreen.screens.first else { return }
        let controller = DockPanelController(screen: main, model: model)
        controller.actions = self
        controllers = [controller]
    }

    private func reloadConfig() {
        if let problem = store.reload() {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "The config file could not be loaded"
            alert.informativeText = problem + "\n\nThe dock is still using the last config that worked."
            alert.runModal()
        } else {
            model.clearIcons()
        }
    }

    // MARK: DockActions

    func activate(_ tile: Tile, from controller: DockPanelController) {
        switch tile.kind {
        case .app:
            if let path = tile.path { AppActions.open(path: path) }
        default:
            break
        }
    }
}
