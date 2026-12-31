import Foundation

/// Every change the dock makes to its own config.
extension ConfigStore {
    func isPinned(_ path: String) -> Bool {
        config.items.contains { $0.kind == .app && $0.path == path }
    }

    func pin(_ path: String, at index: Int? = nil) {
        guard !isPinned(path), !config.items.contains(where: { $0.apps?.contains(path) == true }) else { return }
        update { c in
            let item = DockItem(kind: .app, path: path)
            if let index, index >= 0, index <= c.items.count { c.items.insert(item, at: index) } else { c.items.append(item) }
        }
    }

    func unpin(_ path: String) {
        update { $0.items.removeAll { $0.kind == .app && $0.path == path } }
    }

    func removeItem(id: String) {
        update { $0.items.removeAll { $0.id == id } }
    }

    func addDivider(afterItem id: String) {
        update { c in
            guard let i = c.items.firstIndex(where: { $0.id == id }) else { return }
            c.items.insert(DockItem(kind: .divider), at: i + 1)
        }
    }

    // MARK: Groups

    var groups: [DockItem] { config.items.filter { $0.kind == .group } }

    /// Makes a new group where the app was pinned, or at the end if it was not pinned.
    func createGroup(named name: String, with path: String) {
        update { c in
            let group = DockItem(kind: .group, name: name, apps: [path])
            if let i = c.items.firstIndex(where: { $0.kind == .app && $0.path == path }) {
                c.items[i] = group
            } else {
                c.items.append(group)
            }
        }
    }

    func createEmptyGroup(named name: String) {
        update { $0.items.append(DockItem(kind: .group, name: name, apps: [])) }
    }

    func add(_ path: String, toGroup id: String) {
        update { c in
            c.items.removeAll { $0.kind == .app && $0.path == path }
            for i in c.items.indices where c.items[i].kind == .group {
                c.items[i].apps?.removeAll { $0 == path }
            }
            guard let i = c.items.firstIndex(where: { $0.id == id }) else { return }
            c.items[i].apps = (c.items[i].apps ?? []) + [path]
        }
    }

    /// Takes an app out of its folder and pins it right after the folder. An emptied folder stays until it is deleted.
    func remove(_ path: String, fromGroup id: String) {
        update { c in
            guard let i = c.items.firstIndex(where: { $0.id == id }) else { return }
            c.items[i].apps?.removeAll { $0 == path }
            c.items.insert(DockItem(kind: .app, path: path), at: i + 1)
        }
    }

    /// The folder an app is in, if any.
    func group(containing path: String) -> DockItem? {
        groups.first { $0.apps?.contains(path) == true }
    }

    func renameGroup(id: String, to name: String) {
        update { c in
            guard let i = c.items.firstIndex(where: { $0.id == id }) else { return }
            c.items[i].name = name
        }
    }

    /// Puts the group's apps back on the dock where the group was.
    func ungroup(id: String) {
        update { c in
            guard let i = c.items.firstIndex(where: { $0.id == id }) else { return }
            let apps = (c.items[i].apps ?? []).map { DockItem(kind: .app, path: $0) }
            c.items.replaceSubrange(i...i, with: apps)
        }
    }

    /// Swaps a group with the group before it (`by` -1) or after it (+1). Apps between them stay where they are.
    func moveGroup(id: String, by step: Int) {
        update { c in
            let spots = c.items.indices.filter { c.items[$0].kind == .group }
            guard let at = spots.firstIndex(where: { c.items[$0].id == id }), spots.indices.contains(at + step) else { return }
            c.items.swapAt(spots[at], spots[at + step])
        }
    }

    // MARK: Icon styles

    func editIcon(named name: String, _ change: (inout IconStyle) -> Void) {
        update { c in
            var style = c.icons[name] ?? IconStyle()
            change(&style)
            c.icons[name] = style.isEmpty ? nil : style
        }
    }

    // MARK: Folders

    func addFolder(_ path: String) {
        let home = NSHomeDirectory()
        let short = path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
        guard !config.folders.contains(where: { $0.expandedPath == path }) else { return }
        update { $0.folders.append(DockFolder(path: short)) }
    }

    func removeFolder(id: String) {
        update { $0.folders.removeAll { $0.id == id } }
    }

    func setSort(_ sort: String, folder id: String) {
        update { c in
            guard let i = c.folders.firstIndex(where: { $0.id == id }) else { return }
            c.folders[i].sort = sort
        }
    }

    // MARK: Order

    /// Saves the order the tiles were dragged into. `newPin` is a running app that was dragged among the pinned ones.
    func applyOrder(tileIDs: [String], newPin: (id: String, path: String)?) {
        update { c in
            let items = Dictionary(uniqueKeysWithValues: c.items.map { ($0.id, $0) })
            let folders = Dictionary(uniqueKeysWithValues: c.folders.map { ($0.id, $0) })
            var newItems: [DockItem] = []
            var newFolders: [DockFolder] = []
            for id in tileIDs {
                if let item = items[id] { newItems.append(item) }
                else if let folder = folders[id] { newFolders.append(folder) }
                else if let newPin, newPin.id == id { newItems.append(DockItem(kind: .app, path: newPin.path)) }
            }
            // Nothing may be lost by a reorder.
            for item in c.items where !newItems.contains(where: { $0.id == item.id }) { newItems.append(item) }
            for folder in c.folders where !newFolders.contains(where: { $0.id == folder.id }) { newFolders.append(folder) }
            c.items = newItems
            c.folders = newFolders
        }
    }
}
