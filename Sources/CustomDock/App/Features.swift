import AppKit

/// Memory numbers, settings, displays, hiding, previews and badges.
extension DockCoordinator {
    func setUpFeatures() {
        memoryMonitor = MemoryMonitor(pids: { [weak self] in self?.running.apps.map(\.pid) ?? [] },
                                      publish: { [weak self] in
                                          self?.model.memory = $0
                                          self?.model.ownMemory = $0.isEmpty ? 0 : MemoryReader.ownFootprint()
                                      })
        memoryMonitor?.setEnabled(store.config.settings.showMemory)
        preview = PreviewController(model: model)
        settingsWindow = SettingsWindowController { [unowned self] in
            SettingsView(store: self.store, model: self.model, actions: self.settingsActions(), ticker: SettingsTicker())
        }
        menuBar.onSettings = { [weak self] in self?.settingsWindow?.show() }
        menuBar.rebuild()

        every(3) { [weak self] in self?.refreshBadges() }
        every(0.25) { [weak self] in self?.tick() }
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

    // MARK: Settings window

    func settingsActions() -> SettingsActions {
        var actions = SettingsActions()
        actions.chooseIcon = { [weak self] in self?.chooseIcon(for: $0) }
        actions.resetIcon = { [weak self] in self?.resetIcon(for: $0) }
        actions.setLaunchAtLogin = { on in
            if let problem = LoginItem.set(on) { Automation.report("Open at login could not be changed", problem) }
        }
        actions.hideAppleDock = { [weak self] in self?.hideAppleDock() }
        actions.restoreAppleDock = { [weak self] in self?.restoreAppleDock() }
        actions.setPreviews = { [weak self] on in
            if on, !Permissions.screenRecording {
                let why = "To show a small picture of each window, Custom Dock needs Screen Recording permission. It takes a picture of an app's windows only while you hover that app, and never saves or sends them. macOS will ask you next."
                guard Automation.explainOnce(key: "previews", title: "Window previews", text: why) else { return }
                Permissions.requestScreenRecording()
            }
            self?.store.update { $0.settings.windowPreviews = on }
        }
        actions.setBadges = { [weak self] on in
            if on, !Permissions.accessibility {
                let why = "macOS has no direct way to read another app's badge. Custom Dock reads the badges that Apple's Dock shows, and the list of each app's windows, through Accessibility permission. It does not read what is inside your windows. macOS will ask you next."
                guard Automation.explainOnce(key: "badges", title: "Notification badges", text: why) else { return }
                Permissions.requestAccessibility()
            }
            self?.store.update { $0.settings.badges = on }
        }
        return actions
    }

    private func hideAppleDock() {
        let text = "Custom Dock will save a backup of every Apple Dock setting, then set Apple's Dock to hide itself. "
            + "Bring it back any time with the button in Settings, or by running scripts/restore-apple-dock.sh."
        guard Prompt.confirm(title: "Hide Apple's Dock?", message: text, button: "Hide Apple's Dock") else { return }
        if let problem = AppleDockControl.hide(backupsDir: store.backupsDir) {
            Automation.report("Apple's Dock was not changed", problem)
        }
        repositionSoon()
    }

    private func restoreAppleDock() {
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
