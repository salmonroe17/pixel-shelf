import AppKit
import Combine

/// Ties the config, the running apps, the dock windows and the menu bar together.
final class DockCoordinator: DockActions {
    let store = ConfigStore()
    let running = RunningApps()
    let model: DockModel
    let popup: PopupController
    let menuBar = MenuBarController()
    private(set) var controllers: [DockPanelController] = []
    private var tracker: MouseTracker?
    private var timers: [Timer] = []
    private var bag = Set<AnyCancellable>()
    private var debugSignal: DispatchSourceSignal?
    private var reloadSignal: DispatchSourceSignal?
    // Used by Features.swift.
    var memoryMonitor: MemoryMonitor?
    var settingsWindow: SettingsWindowController?
    /// What the settings window edits. It reaches the real config only on Apply.
    var draft: ConfigStore?
    var draftModel: DockModel?
    /// The real config as it was when the draft last matched it.
    var draftBase = DockConfig()
    let settingsTicker = SettingsTicker()
    var preview: PreviewController?
    var previewWork: DispatchWorkItem?
    var previewCandidate: String?
    var previewLeftAt: Date?
    /// Folders that open on hover: the one waiting to open, and when the pointer left the open one.
    var drawerWork: DispatchWorkItem?
    var drawerCandidate: String?
    var drawerLeftAt: Date?
    var shownDisplays = "main"

    init() {
        model = DockModel(store: store, running: running)
        popup = PopupController(model: model)
        menuBar.onReload = { [weak self] in self?.reloadConfig() }
        setUpFeatures()
        rebuildPanels()

        tracker = MouseTracker { [weak self] point in self?.pointerMoved(point) }
        // Pointer moves are not always reported while something is being dragged, so check then too.
        every(0.12) { [weak self] in
            if NSEvent.pressedMouseButtons != 0 { self?.pointerMoved(NSEvent.mouseLocation) }
        }
        every(10) { [weak self] in self?.refreshTrash() }
        refreshTrash()

        // The windows are resized after the tiles or settings change.
        model.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.controllers.forEach { $0.reposition() } }
            .store(in: &bag)
        store.$config.dropFirst().receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.syncDraft() }
            .store(in: &bag)
        store.$config.map(\.settings).removeDuplicates().dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.settingsChanged() }
            .store(in: &bag)
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in self?.rebuildPanels() }
        installDebugSignal()
    }

    func every(_ interval: TimeInterval, _ work: @escaping () -> Void) {
        let timer = Timer(timeInterval: interval, repeats: true) { _ in work() }
        RunLoop.main.add(timer, forMode: .common)
        timers.append(timer)
    }

    private func pointerMoved(_ point: NSPoint) {
        controllers.forEach { $0.pointerMoved(point) }
        featuresPointerMoved(point)
        drawerPointerMoved(point)
    }

    func rebuildPanels() {
        popup.close()
        controllers.forEach { $0.close() }
        controllers = screensToUse().map {
            let controller = DockPanelController(screen: $0, model: model, startHidden: !store.config.settings.visible)
            controller.actions = self
            controller.isBusy = { [weak self] in self.map { $0.popup.isOpen || ($0.preview?.isOpen ?? false) } ?? false }
            return controller
        }
        updateHiding()
    }

    func reloadConfig() {
        if let problem = store.reload() {
            Automation.report("The config file could not be loaded",
                              problem + "\n\nThe dock is still using the last config that worked.")
        } else {
            model.clearIcons()
        }
    }

    func refreshTrash() {
        let full = TrashService.isFull() ?? false
        if model.trashFull != full { model.trashFull = full }
    }

    private func installDebugSignal() {
        signal(SIGUSR1, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
        source.setEventHandler { [weak self] in
            guard let self else { return }
            MainActor.assumeIsolated {
                Snapshot.live(controllers: self.controllers, model: self.model, dir: self.store.dir.appendingPathComponent("debug"))
            }
        }
        source.resume()
        debugSignal = source
        // kill -USR2 <pid> reloads the config, the same as the menu item.
        signal(SIGUSR2, SIG_IGN)
        let reload = DispatchSource.makeSignalSource(signal: SIGUSR2, queue: .main)
        reload.setEventHandler { [weak self] in self?.reloadConfig() }
        reload.resume()
        reloadSignal = reload
    }

    // MARK: Clicks

    func pressed(_ tile: Tile?) {
        if popup.isOpen, popup.ownerID != tile?.id { popup.close() }
        preview?.close()
        previewCandidate = nil
        previewWork?.cancel()
    }

    func activate(_ tile: Tile, from controller: DockPanelController) {
        switch tile.kind {
        case .app:
            if let path = tile.path {
                if !tile.running { controller.bounce(tile) }
                AppActions.open(path: path)
            }
        case .group:
            togglePopup(for: tile, from: controller)
        case .folder:
            togglePopup(for: tile, from: controller)
        case .trash:
            TrashService.open()
        case .divider:
            break
        }
    }

    private func entries(for tile: Tile) -> [PopupEntry] {
        if tile.kind == .folder { return tile.path.map { folderEntries(tile, path: $0) } ?? [] }
        let settings = store.config.settings
        return tile.members.map {
            let app = running.app(atPath: $0)
            let bytes = app.flatMap { model.memory[$0.pid] } ?? 0
            return PopupEntry(title: DockModel.displayName($0), path: $0, running: app != nil,
                              memory: settings.showMemory && bytes > 0 ? DockModel.short(bytes) : nil,
                              badge: settings.badges ? model.badges[$0] : nil)
        }
    }

    /// A click opens the drawer, or shuts it. With folders that open on hover it is already open, and a click leaves it so.
    private func togglePopup(for tile: Tile, from controller: DockPanelController) {
        if popup.ownerID == tile.id {
            if !store.config.settings.hoverFolders { popup.close() }
            return
        }
        openDrawer(for: tile, from: controller)
    }

    func openDrawer(for tile: Tile, from controller: DockPanelController) {
        let entries = entries(for: tile)
        drawerLeftAt = nil
        popup.onChoose = { entry in
            if entry.action == "reveal" {
                NSWorkspace.shared.open(URL(fileURLWithPath: entry.path))
            } else if tile.kind == .group {
                AppActions.open(path: entry.path)
            } else {
                NSWorkspace.shared.open(URL(fileURLWithPath: entry.path))
            }
        }
        popup.menuFor = { [weak self] entry in self?.popupMenu(entry: entry, owner: tile) }
        popup.show(ownerID: tile.id, title: tile.name, entries: entries,
                   anchor: controller.anchor(for: tile), floor: controller.panel.frame.minY,
                   screen: controller.screen, animated: !model.reduceMotion)
    }

    private func folderEntries(_ tile: Tile, path: String) -> [PopupEntry] {
        let url = URL(fileURLWithPath: path)
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        var files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])) ?? []
        let sort = store.config.folders.first { $0.id == tile.id }?.sort ?? "name"
        if sort == "date" {
            func date(_ u: URL) -> Date { (try? u.resourceValues(forKeys: Set(keys)).contentModificationDate) ?? .distantPast }
            files.sort { date($0) > date($1) }
        } else {
            files.sort { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        }
        var entries = files.prefix(PopupGeometry.capacity - 1).map {
            PopupEntry(title: DockModel.displayName($0.path), path: $0.path)
        }
        entries.append(PopupEntry(title: "Open in Finder", path: path, action: "reveal"))
        return entries
    }

    // MARK: Dragging tiles

    func finishDrag(of tile: Tile, order: [Tile]?) {
        guard let order else {
            removeFromDock(tile)
            return
        }
        let newPin = (!tile.pinned && tile.kind == .app) ? tile.path.map { (id: tile.id, path: $0) } : nil
        store.applyOrder(tileIDs: order.map(\.id), newPin: newPin)
    }

    func drop(_ tile: Tile, intoFolder id: String) {
        if let path = tile.path { store.add(path, toGroup: id) }
    }

    func removeFromDock(_ tile: Tile) {
        switch tile.kind {
        case .app: if tile.pinned { store.removeItem(id: tile.id) }
        case .folder: store.removeFolder(id: tile.id)
        default: break
        }
    }

    // MARK: Files dragged onto the dock

    func dragOperation(for files: [URL], on tile: Tile?) -> NSDragOperation {
        guard !files.isEmpty else { return [] }
        switch tile?.kind {
        case .trash: return .move
        case .folder: return .move
        case .app: return .generic
        case .group: return []
        default:
            let apps = files.allSatisfy { $0.pathExtension == "app" }
            let folders = files.allSatisfy { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            return apps || folders ? .link : []
        }
    }

    func drop(_ files: [URL], on tile: Tile?, tileIndex: Int) -> Bool {
        switch tile?.kind {
        case .trash:
            TrashService.trash(files)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.refreshTrash() }
            return true
        case .folder:
            guard let dest = tile?.path else { return false }
            for file in files {
                let target = URL(fileURLWithPath: dest).appendingPathComponent(file.lastPathComponent)
                do { try FileManager.default.moveItem(at: file, to: target) }
                catch { Automation.report("Could not move \(file.lastPathComponent)", error.localizedDescription) }
            }
            return true
        case .app:
            guard let path = tile?.path else { return false }
            AppActions.open(files: files, withApp: path)
            return true
        case .group:
            return false
        default:
            // Dropped on the shelf itself: pin apps where they landed, add folders to the folder area.
            let before = model.tiles.prefix(tileIndex).filter { t in store.config.items.contains { $0.id == t.id } }.count
            var index = before
            var used = false
            for file in files {
                if file.pathExtension == "app" {
                    store.pin(file.standardizedFileURL.path, at: index)
                    index += 1
                    used = true
                } else if (try? file.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    store.addFolder(file.standardizedFileURL.path)
                    used = true
                }
            }
            return used
        }
    }
}
