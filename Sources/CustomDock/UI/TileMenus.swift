import AppKit

/// The right-click menus.
extension DockCoordinator {
    func menu(for tile: Tile, from controller: DockPanelController) -> NSMenu? {
        let menu = NSMenu()
        menu.autoenablesItems = false
        switch tile.kind {
        case .app: appItems(tile).forEach(menu.addItem)
        case .group: groupItems(tile, controller).forEach(menu.addItem)
        case .folder: folderItems(tile, controller).forEach(menu.addItem)
        case .trash:
            menu.addItem(ActionItem("Open") { TrashService.open() })
            menu.addItem(ActionItem("Empty Trash") { [weak self] in
                if TrashService.empty() { self?.refreshTrash() }
            })
        case .divider:
            guard tile.pinned else { return nil }
            menu.addItem(ActionItem("Remove Divider") { [weak self] in self?.store.removeItem(id: tile.id) })
        }
        return menu
    }

    private func appItems(_ tile: Tile) -> [NSMenuItem] {
        guard let path = tile.path else { return [] }
        var items: [NSMenuItem] = windowItems(for: tile)
        if !items.isEmpty { items.append(.separator()) }
        if !tile.running { items.append(ActionItem("Open") { AppActions.open(path: path) }) }

        var options: [NSMenuItem] = [
            ActionItem("Keep in Dock", checked: tile.pinned) { [weak self] in
                if tile.pinned { self?.store.removeItem(id: tile.id) } else { self?.store.pin(path) }
            },
            ActionItem("Open at Login", checked: Automation.isLoginItem(path)) {
                Automation.toggleLoginItem(path: path, name: tile.name)
            },
            ActionItem("Show in Finder") { AppActions.reveal(path) },
        ]
        if tile.pinned {
            options.append(.separator())
            options.append(ActionItem("Add Divider After") { [weak self] in self?.store.addDivider(afterItem: tile.id) })
        }
        items.append(ActionItem.submenu("Options", options))

        var groupItems: [NSMenuItem] = store.groups.map { group in
            ActionItem(group.name ?? "Folder") { [weak self] in self?.store.add(path, toGroup: group.id) }
        }
        if !groupItems.isEmpty { groupItems.append(.separator()) }
        groupItems.append(ActionItem("New Folder") { [weak self] in
            if let name = Prompt.text(title: "New Folder", message: "Name the folder that \(tile.name) goes into.", value: "Folder") {
                self?.store.createGroup(named: name, with: path)
            }
        })
        items.append(ActionItem.submenu("Move to Folder", groupItems))
        items.append(contentsOf: iconItems(path: path, name: tile.name, styles: true))

        if !tile.running, tile.pinned {
            items.append(.separator())
            items.append(ActionItem("Remove from Dock") { [weak self] in self?.store.removeItem(id: tile.id) })
        }
        if tile.running, let app = AppActions.running(tile.pid) {
            items.append(.separator())
            items.append(ActionItem(app.isHidden ? "Show" : "Hide") { if app.isHidden { app.unhide() } else { app.hide() } })
            items.append(ActionItem("Quit") { app.terminate() })
            items.append(ActionItem("Force Quit") {
                // Unsaved work in the app is lost, so this one asks first.
                if Prompt.confirm(title: "Force quit \(tile.name)?", message: "Anything unsaved in \(tile.name) will be lost.", button: "Force Quit") {
                    app.forceTerminate()
                }
            })
        }
        return items
    }

    private func groupItems(_ tile: Tile, _ controller: DockPanelController) -> [NSMenuItem] {
        [
            ActionItem("Open") { [weak self] in self?.activate(tile, from: controller) },
            ActionItem("Rename") { [weak self] in self?.renameFolder(tile.id) },
            ActionItem("Add App") { [weak self] in self?.showAddAppMenu(folder: tile.id) },
        ] + iconItems(path: "", name: tile.name, styles: true) + [
            .separator(),
            ActionItem("Ungroup") { [weak self] in self?.store.ungroup(id: tile.id) },
            ActionItem("Delete Folder") { [weak self] in
                let text = "The \(tile.members.count) apps in it leave the dock. The apps themselves are not deleted."
                if Prompt.confirm(title: "Delete the folder \(tile.name)?", message: text, button: "Delete Folder") {
                    self?.store.removeItem(id: tile.id)
                }
            },
        ]
    }

    private func folderItems(_ tile: Tile, _ controller: DockPanelController) -> [NSMenuItem] {
        guard let path = tile.path else { return [] }
        let sort = store.config.folders.first { $0.id == tile.id }?.sort ?? "name"
        return [
            ActionItem("Open in Finder") { NSWorkspace.shared.open(URL(fileURLWithPath: path)) },
            ActionItem.submenu("Sort By", [
                ActionItem("Name", checked: sort == "name") { [weak self] in self?.store.setSort("name", folder: tile.id) },
                ActionItem("Date Modified", checked: sort == "date") { [weak self] in self?.store.setSort("date", folder: tile.id) },
            ]),
        ] + iconItems(path: path, name: tile.name) + [
            .separator(),
            ActionItem("Remove from Dock") { [weak self] in self?.store.removeFolder(id: tile.id) },
        ]
    }

    func popupMenu(entry: PopupEntry, owner: Tile) -> NSMenu? {
        guard entry.action == nil else { return nil }
        let menu = NSMenu()
        menu.autoenablesItems = false
        if owner.kind == .group {
            menu.addItem(ActionItem("Open") { AppActions.open(path: entry.path) })
            menu.addItem(ActionItem("Show in Finder") { AppActions.reveal(entry.path) })
            menu.addItem(.separator())
            menu.addItem(ActionItem("Remove from Folder") { [weak self] in
                self?.popup.close()
                self?.store.remove(entry.path, fromGroup: owner.id)
            })
        } else {
            menu.addItem(ActionItem("Open") { NSWorkspace.shared.open(URL(fileURLWithPath: entry.path)) })
            menu.addItem(ActionItem("Show in Finder") { AppActions.reveal(entry.path) })
            menu.addItem(.separator())
            menu.addItem(ActionItem("Move to Trash") { [weak self] in
                self?.popup.close()
                TrashService.trash([URL(fileURLWithPath: entry.path)])
            })
        }
        return menu
    }

    // MARK: Icon replacements

    func iconItems(path: String, name: String, styles: Bool = false) -> [NSMenuItem] {
        var items: [NSMenuItem] = []
        if styles {
            let own = store.config.icons[name]
            var styleItems: [NSMenuItem] = [ActionItem("Same as All Apps", checked: own?.style == nil) { [weak self] in
                self?.store.editIcon(named: name) { $0.style = nil }
            }]
            styleItems += Tokens.Icon.styleNames.map { option in
                ActionItem(option.name, checked: own?.style == option.id) { [weak self] in
                    self?.store.editIcon(named: name) { $0.style = option.id }
                }
            }
            var colorItems: [NSMenuItem] = [
                ActionItem("Same as All Apps", checked: own?.color == nil) { [weak self] in
                    self?.store.editIcon(named: name) { $0.color = nil }
                },
                ActionItem("Automatic", checked: own?.color == "auto") { [weak self] in
                    self?.store.editIcon(named: name) { $0.color = "auto" }
                },
            ]
            colorItems += Tokens.Icon.colors.map { c in
                ActionItem(c.name, checked: own?.color == c.hex) { [weak self] in
                    self?.store.editIcon(named: name) { $0.color = c.hex }
                }
            }
            items += [
                ActionItem.submenu("Style", styleItems),
                ActionItem.submenu("Colour", colorItems),
                ActionItem("Letters") { [weak self] in self?.setLetters(named: name) },
                .separator(),
            ]
        }
        items.append(ActionItem("Replace Icon") { [weak self] in self?.chooseIcon(named: name) })
        if model.customIconURL(named: name) != nil {
            items.append(ActionItem("Reset Icon") { [weak self] in self?.resetIcon(named: name) })
        }
        return [ActionItem.submenu("Icon", items)]
    }
}
