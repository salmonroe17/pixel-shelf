import AppKit

/// Memory numbers, settings, displays, hiding, previews and badges.
extension DockCoordinator {
    func setUpFeatures() {
        memoryMonitor = MemoryMonitor(pids: { [weak self] in self?.running.apps.map(\.pid) ?? [] },
                                      publish: { [weak self] in
                                          self?.model.memory = $0
                                          self?.model.ownMemory = $0.isEmpty ? 0 : MemoryReader.ownFootprint()
                                          self?.model.systemMemory = $0.isEmpty ? nil : MemoryReader.system()
                                      })
        memoryMonitor?.setEnabled(store.config.settings.showMemory)
        preview = PreviewController(model: model)
        let draft = ConfigStore(draftOf: store)
        let draftModel = DockModel(store: draft, running: running)
        self.draft = draft
        self.draftModel = draftModel
        draftBase = store.config
        settingsWindow = SettingsWindowController { [unowned self] in
            SettingsView(store: draft, model: draftModel, actions: self.settingsActions(), ticker: self.settingsTicker)
        }
        menuBar.onSettings = { [weak self] in self?.settingsWindow?.show() }
        menuBar.quickItems = { [weak self] in self?.quickItems() ?? [] }
        menuBar.rebuild()

        every(3) { [weak self] in self?.refreshBadges() }
        every(Tokens.Motion.hideCheck) { [weak self] in self?.tick() }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didActivateApplicationNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.updateHiding()
                // A Space change is still sliding when the notice arrives, so look again once it has settled.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self?.updateHiding() }
            }
        }
    }

    func settingsChanged() {
        let settings = store.config.settings
        memoryMonitor?.setEnabled(settings.showMemory)
        if settings.displays != shownDisplays { rebuildPanels() }
        if !settings.visible { popup.close(); preview?.close() }
        controllers.forEach { $0.forcedHidden = !settings.visible }
        updateHiding()
        refreshBadges()
        model.objectWillChange.send()
    }

    func screensToUse() -> [NSScreen] {
        shownDisplays = store.config.settings.displays
        if shownDisplays == "all" { return NSScreen.screens }
        return NSScreen.screens.first.map { [$0] } ?? []
    }

    /// Hidden when the setting is on, and on any display that is showing a full-screen Space.
    func updateHiding() {
        let auto = store.config.settings.autoHide
        for controller in controllers {
            controller.wantsHidden = auto || FullScreenDetector.isFullScreen(controller.screen)
        }
    }

    private func tick() {
        drawerTick()
        let busy = popup.isOpen || (preview?.isOpen ?? false)
        controllers.forEach { $0.autoHideTick(busy: busy) }
        if let left = previewLeftAt, Date().timeIntervalSince(left) > 0.35 {
            preview?.close()
            previewLeftAt = nil
        }
    }

    // MARK: Badges and window lists (Accessibility)

    func refreshBadges() {
        let wanted = store.config.settings.badges && Permissions.accessibility
        let badges = wanted ? AccessibilityReader.badges() : [:]
        if model.badges != badges { model.badges = badges }
    }

    func windowItems(for tile: Tile) -> [NSMenuItem] {
        guard tile.running, let pid = tile.pid, store.config.settings.badges || store.config.settings.windowPreviews else { return [] }
        return AccessibilityReader.windows(of: pid).prefix(12).map { window in
            ActionItem(window.title) { AccessibilityReader.raise(window, pid: pid) }
        }
    }

    // MARK: Window previews (Screen Recording)

    func featuresPointerMoved(_ point: NSPoint) {
        guard let preview else { return }
        let hovered = controllers.first { $0.state.hoveredID != nil }
        let tile = hovered.flatMap { c in model.tiles.first { $0.id == c.state.hoveredID } }
        let allowed = store.config.settings.windowPreviews && Permissions.screenRecording && !popup.isOpen
        if allowed, let controller = hovered, let tile, tile.kind == .app, tile.running, let pid = tile.pid, controller.state.drag == nil {
            previewLeftAt = nil
            guard preview.ownerID != tile.id, previewCandidate != tile.id else { return }
            previewCandidate = tile.id
            previewWork?.cancel()
            let work = DispatchWorkItem { [weak self] in
                Task { [weak self] in
                    let shots = await WindowPreviews.capture(pid: pid)
                    await MainActor.run { [weak self] in
                        guard let self, self.previewCandidate == tile.id, controller.state.hoveredID == tile.id else { return }
                        self.preview?.show(ownerID: tile.id, pid: pid, shots: shots,
                                           anchorX: controller.anchor(for: tile).x, bottomY: controller.panel.frame.maxY,
                                           screen: controller.screen)
                    }
                }
            }
            previewWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Tokens.Motion.previewDelay, execute: work)
        } else {
            previewCandidate = nil
            previewWork?.cancel()
            guard preview.isOpen else { return }
            if preview.frame.insetBy(dx: -8, dy: -8).contains(point) {
                previewLeftAt = nil
            } else if previewLeftAt == nil {
                previewLeftAt = Date()
            }
        }
    }

    // MARK: Quick settings in the menu bar menu

    func quickItems() -> [NSMenuItem] {
        let s = store.config.settings
        func toggle(_ title: String, _ on: Bool, _ change: @escaping (inout DockSettings) -> Void) -> NSMenuItem {
            ActionItem(title, checked: on) { [weak self] in self?.store.update { change(&$0.settings) } }
        }
        return [
            toggle("Show Dock", s.visible) { $0.visible.toggle() },
            toggle("Hide When Not in Use", s.autoHide) { $0.autoHide.toggle() },
            .separator(),
            toggle("Memory Numbers", s.showMemory) { $0.showMemory.toggle() },
            toggle("Pixelated Icons", s.pixelated) { $0.pixelated.toggle() },
            toggle("Black and White Icons", s.monochrome) { $0.monochrome.toggle() },
            .separator(),
            AppleDockControl.hiddenByUs
                ? ActionItem("Bring Apple's Dock Back") { [weak self] in self?.restoreAppleDock() }
                : ActionItem("Hide Apple's Dock") { [weak self] in self?.hideAppleDock() },
        ]
    }

    // MARK: Folders, from the settings window

    /// These are used by the dock's own menus, which change the dock at once, and by Settings, which passes its draft.
    func newFolder(in target: ConfigStore? = nil) {
        let store = target ?? self.store
        if let name = Prompt.text(title: "New Folder", message: "Name the folder. Add apps to it afterwards.", value: "Folder") {
            store.createEmptyGroup(named: name)
        }
    }

    func renameFolder(_ id: String, in target: ConfigStore? = nil) {
        let store = target ?? self.store
        guard let group = store.groups.first(where: { $0.id == id }),
              let name = Prompt.text(title: "Rename Folder", message: "", value: group.name ?? "") else { return }
        // The custom icon is filed under the folder's name, so it moves with the rename.
        if let old = model.customIconURL(named: group.name ?? "") {
            // Copied, not moved: a rename in Settings may still be discarded.
            try? FileManager.default.copyItem(at: old, to: store.iconsDir.appendingPathComponent(name + ".png"))
        }
        store.renameGroup(id: id, to: name)
        model.clearIcons()
        draftModel?.clearIcons()
    }

    /// A menu of the apps that are on the dock but not in a folder yet.
    func showAddAppMenu(folder id: String, in target: ConfigStore? = nil) {
        let store = target ?? self.store
        var paths = store.config.items.filter { $0.kind == .app }.compactMap(\.path)
        for app in running.apps where !paths.contains(app.path) && !store.groups.contains(where: { $0.apps?.contains(app.path) == true }) {
            paths.append(app.path)
        }
        let menu = NSMenu()
        menu.autoenablesItems = false
        if paths.isEmpty {
            menu.addItem(ActionItem("Every app is already in a folder", enabled: false) {})
        }
        for path in paths {
            menu.addItem(ActionItem(DockModel.displayName(path)) { store.add(path, toGroup: id) })
        }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    func chooseIcon(named name: String) {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png]
        panel.message = "Choose a PNG to use for \(name). Small pixel art works best, for example 32 by 32."
        guard panel.runModal() == .OK, let source = panel.url else { return }
        let target = store.iconsDir.appendingPathComponent(name + ".png")
        try? FileManager.default.removeItem(at: target)
        do {
            try FileManager.default.copyItem(at: source, to: target)
            model.clearIcons()
            draftModel?.clearIcons()
        draftModel?.clearIcons()
        } catch {
            Automation.report("The icon could not be saved", error.localizedDescription)
        }
    }

    func setLetters(named name: String, in target: ConfigStore? = nil) {
        let store = target ?? self.store
        guard let text = Prompt.text(title: "Letters for \(name)", message: "One or two letters.", value: model.style(named: name).text) else { return }
        store.editIcon(named: name) { $0.text = String(text.prefix(2)) }
    }

    func resetIcon(named name: String) {
        if let url = model.customIconURL(named: name) { try? FileManager.default.removeItem(at: url) }
        model.clearIcons()
        draftModel?.clearIcons()
    }

    // MARK: Settings window

    /// Called whenever the real config changes. A draft with no edits of its own follows along, so Settings
    /// shows what the dock shows. A draft with edits is left alone, and Apply then wins.
    func syncDraft() {
        guard let draft else { return }
        if draft.config == draftBase { draft.replace(with: store.config) }
        draftBase = store.config
        settingsTicker.bump()
    }

    func settingsActions() -> SettingsActions {
        var actions = SettingsActions()
        actions.hasChanges = { [weak self] in
            guard let self, let draft = self.draft else { return false }
            return draft.config != self.store.config
        }
        actions.apply = { [weak self] in
            guard let self, let draft = self.draft else { return }
            self.draftBase = draft.config
            self.store.replace(with: draft.config)
            self.settingsTicker.bump()
        }
        actions.discard = { [weak self] in
            guard let self, let draft = self.draft else { return }
            self.draftBase = self.store.config
            draft.replace(with: self.store.config)
            self.settingsTicker.bump()
        }
        actions.chooseIcon = { [weak self] in self?.chooseIcon(named: DockModel.displayName($0)) }
        actions.resetIcon = { [weak self] in self?.resetIcon(named: DockModel.displayName($0)) }
        actions.chooseFolderIcon = { [weak self] in self?.chooseIcon(named: $0) }
        actions.resetFolderIcon = { [weak self] in self?.resetIcon(named: $0) }
        actions.newFolder = { [weak self] in self?.newFolder(in: self?.draft) }
        actions.autoArrange = { [weak self] in
            guard let self, let draft = self.draft else { return }
            if draft.arrangeIntoFolders() == 0 {
                Automation.report("Nothing to arrange", "No two apps on the dock are of the same kind, so no folders were suggested.")
            }
            self.draftModel?.clearIcons()
        }
        actions.moveApp = { [weak self] path, folder in
            guard let draft = self?.draft, path.hasSuffix(".app") else { return }
            if let folder {
                draft.add(path, toGroup: folder)
            } else if let old = draft.group(containing: path) {
                draft.remove(path, fromGroup: old.id)
            }
        }
        actions.editIcon = { [weak self] name, change in self?.draft?.editIcon(named: name, change) }
        actions.setLetters = { [weak self] in self?.setLetters(named: $0, in: self?.draft) }
        actions.setDay = { [weak self] which in
            guard let draft = self?.draft else { return }
            let current = which == "birthday" ? draft.config.settings.birthday : draft.config.settings.anniversary
            guard let text = Prompt.text(title: which == "birthday" ? "Birthday" : "Anniversary",
                                         message: "Month and day, for example 06-15 or Jun 15. Type none to clear it.",
                                         value: current.isEmpty ? "" : DesignCalendar.pretty(current)) else { return }
            let cleared = text.lowercased() == "none"
            guard cleared || DesignCalendar.parse(text) != nil else {
                Automation.report("That is not a date", "Use a month and a day, for example 06-15 or Jun 15.")
                return
            }
            let value = cleared ? "" : (DesignCalendar.parse(text) ?? "")
            draft.update { if which == "birthday" { $0.settings.birthday = value } else { $0.settings.anniversary = value } }
        }
        actions.renameFolder = { [weak self] in self?.renameFolder($0, in: self?.draft) }
        actions.ungroup = { [weak self] in self?.draft?.ungroup(id: $0) }
        actions.moveFolder = { [weak self] id, step in self?.draft?.moveGroup(id: id, by: step) }
        actions.addApp = { [weak self] in self?.showAddAppMenu(folder: $0, in: self?.draft) }
        actions.removeApp = { [weak self] path, id in self?.draft?.remove(path, fromGroup: id) }
        actions.setLaunchAtLogin = { on in
            if let problem = LoginItem.set(on) { Automation.report("Starting at login could not be changed", problem) }
        }
        actions.hideAppleDock = { [weak self] in self?.hideAppleDock() }
        actions.restoreAppleDock = { [weak self] in self?.restoreAppleDock() }
        actions.setPreviews = { [weak self] on in
            if on, !Permissions.screenRecording {
                let why = "To show a small picture of each window, Pixel Shelf needs Screen Recording permission. It takes a picture of an app's windows only while you hover that app, and never saves or sends them. macOS will ask you next."
                guard Automation.explainOnce(key: "previews", title: "Window previews", text: why) else { return }
                Permissions.requestScreenRecording()
            }
            self?.draft?.update { $0.settings.windowPreviews = on }
        }
        actions.setBadges = { [weak self] on in
            if on, !Permissions.accessibility {
                let why = "macOS has no direct way to read another app's badge. Pixel Shelf reads the badges that Apple's Dock shows, and the list of each app's windows, through Accessibility permission. It does not read what is inside your windows. macOS will ask you next."
                guard Automation.explainOnce(key: "badges", title: "Notification badges", text: why) else { return }
                Permissions.requestAccessibility()
            }
            self?.draft?.update { $0.settings.badges = on }
        }
        return actions
    }

    func hideAppleDock() {
        let text = "Pixel Shelf will save a backup of every Apple Dock setting, then set Apple's Dock to hide itself. "
            + "Bring it back any time with the button in Settings, or by running scripts/restore-apple-dock.sh."
        guard Prompt.confirm(title: "Hide Apple's Dock?", message: text, button: "Hide Apple's Dock") else { return }
        if let problem = AppleDockControl.hide(backupsDir: store.backupsDir) {
            Automation.report("Apple's Dock was not changed", problem)
        }
        repositionSoon()
    }

    func restoreAppleDock() {
        if let problem = AppleDockControl.restore(backupsDir: store.backupsDir) {
            Automation.report("Apple's Dock could not be restored", problem)
        }
        repositionSoon()
    }

    /// Apple's Dock takes a moment to restart, and the free screen area changes when it does.
    private func repositionSoon() {
        for delay in [1.0, 2.5, 5.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.controllers.forEach { $0.reposition() }
            }
        }
    }
}
