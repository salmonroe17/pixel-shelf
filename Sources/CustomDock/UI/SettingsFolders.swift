import SwiftUI

/// The Folders tab: make folders, drag apps in and out, and set each folder's icon.
extension SettingsView {
    var folders: some View {
        Group {
            HStack(alignment: .center, spacing: 12) {
                caption("A folder is one tile on the dock. Apps inside it leave the dock and show in a drawer when you click the folder. Drag apps between the boxes below, or drag an app onto a folder on the dock itself.")
                Spacer(minLength: 8)
                Button("New Folder") { actions.newFolder() }.buttonStyle(.borderedProminent)
            }
            HStack(alignment: .center, spacing: 12) {
                caption("Or let Pixel Shelf sort the apps on the dock into folders by kind, such as Code, Design and Chat. Each folder gets a name, two letters and a colour, which you can change. Nothing is final until you press Apply.")
                Spacer(minLength: 8)
                Button("Auto Arrange") { actions.autoArrange() }
            }
            if !store.groups.isEmpty {
                caption("Folders, in the order they sit on the dock. Use the arrows to move one. Click a folder to see what is inside.")
            }
            ForEach(Array(store.groups.enumerated()), id: \.element.id) { index, group in
                folderCard(group, index: index, count: store.groups.count)
            }
            card("On the dock") {
                block {
                    if dockApps.isEmpty {
                        caption("Every app is in a folder. Drag one here to put it back on the dock.")
                    } else {
                        FlowLayout(spacing: 6) {
                            ForEach(dockApps, id: \.self) { path in appChip(path, folder: nil) }
                        }
                    }
                }
                .contentShape(Rectangle())
                .dropDestination(for: String.self) { paths, _ in
                    paths.forEach { actions.moveApp($0, nil) }
                    return true
                } isTargeted: { ticker.dropTarget = $0 ? "dock" : (ticker.dropTarget == "dock" ? nil : ticker.dropTarget) }
            }
            .overlay(dropRing("dock"))
        }
    }

    private var dockApps: [String] {
        store.config.items.filter { $0.kind == .app }.compactMap(\.path)
    }

    /// One folder as a row that opens. Shut, the rows read as a list in dock order.
    private func folderCard(_ group: DockItem, index: Int, count: Int) -> some View {
        let name = group.name ?? "Folder"
        let apps = group.apps ?? []
        let open = ticker.openFolders.contains(group.id)
        return card {
            HStack(spacing: 10) {
                Button {
                    if open { ticker.openFolders.remove(group.id) } else { ticker.openFolders.insert(group.id) }
                } label: {
                    HStack(spacing: 10) {
                        PhosphorIcon(icon: open ? .caretDown : .caretRight, size: 12).foregroundStyle(.secondary)
                        folderIcon(group)
                        Text(name).font(.system(size: 13, weight: .semibold))
                        Text(apps.count == 1 ? "1 app" : "\(apps.count) apps").font(.system(size: 11)).foregroundStyle(.secondary)
                        Spacer(minLength: 8)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(name), \(open ? "hide" : "show") its apps")
                moveButton(.arrowUp, "Move \(name) earlier", enabled: index > 0) { actions.moveFolder(group.id, -1) }
                moveButton(.arrowDown, "Move \(name) later", enabled: index < count - 1) { actions.moveFolder(group.id, 1) }
            }
            .padding(.horizontal, Tokens.Settings.rowPadX)
            .padding(.vertical, Tokens.Settings.rowPadY)
            if open {
                line
                block {
                    if apps.isEmpty {
                        caption("Empty. Drag apps here.")
                    } else {
                        FlowLayout(spacing: 6) {
                            ForEach(apps, id: \.self) { path in appChip(path, folder: group.id) }
                        }
                    }
                }
                .contentShape(Rectangle())
                line
                folderLook(name)
                line
                HStack(spacing: 8) {
                    Button("Change Icon") { actions.chooseFolderIcon(name) }
                    if model.customIconURL(named: name) != nil {
                        Button("Reset Icon") { actions.resetFolderIcon(name) }
                    }
                    Button("Rename") { actions.renameFolder(group.id) }
                    Spacer(minLength: 8)
                    Button("Delete") { actions.ungroup(group.id) }.help("Deletes the folder. Its apps go back on the dock.")
                }
                .padding(.horizontal, Tokens.Settings.rowPadX)
                .padding(.vertical, Tokens.Settings.rowPadY)
            }
        }
        .dropDestination(for: String.self) { paths, _ in
            paths.forEach { actions.moveApp($0, group.id) }
            return true
        } isTargeted: { ticker.dropTarget = $0 ? group.id : (ticker.dropTarget == group.id ? nil : ticker.dropTarget) }
        .overlay(dropRing(group.id))
    }

    /// How the folder's tile is drawn: what is inside it, letters, or a tint, and in which colour.
    private func folderLook(_ name: String) -> some View {
        let own = store.config.icons[name]
        let look = own?.style ?? "apps"
        let letters = look == "letters" || look == "badge"
        return block {
            Text("Look")
            choice(Tokens.Icon.folderLooks.map { ($0.name, $0.id) }, look) { v in actions.editIcon(name) { $0.style = v } }
            colorRow(selected: own?.color, noneTitle: letters || look == "tint" ? "Same as all" : "Shelf colour") { v in actions.editIcon(name) { $0.color = v } }
            caption("4 apps, 9 apps and First show what is inside. Both is the letters with the apps above them.")
            if letters { Button("Letters: \(model.style(named: name).text)") { actions.setLetters(name) } }
            if model.customIconURL(named: name) != nil { caption("This folder uses a picture of your own. Reset Icon brings the look back.") }
        }
    }

    private func moveButton(_ icon: Phosphor, _ label: String, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { PhosphorIcon(icon: icon, size: 13).frame(width: 16, height: 16) }
            .disabled(!enabled)
            .help(label)
            .accessibilityLabel(label)
    }

    private func dropRing(_ id: String) -> some View {
        RoundedRectangle(cornerRadius: Tokens.Settings.cardRadius)
            .stroke(Color.accentColor, lineWidth: ticker.dropTarget == id ? 2 : 0)
            .allowsHitTesting(false)
    }

    private func folderIcon(_ group: DockItem) -> some View {
        let colors = ShelfColors.resolve(style: model.activeStyle, dark: scheme == .dark)
        return Group {
            if let tile = model.tiles.first(where: { $0.id == group.id }), let image = model.icon(for: tile, colors: colors) {
                Image(decorative: image, scale: 1).interpolation(s.pixelated ? .none : .high).resizable()
            } else {
                PhosphorIcon(icon: .folder, size: 22)
            }
        }
        .frame(width: 32, height: 32)
    }

    /// One app, draggable. Inside a folder it also has a button that puts it back on the dock.
    private func appChip(_ path: String, folder: String?) -> some View {
        let name = DockModel.displayName(path)
        return HStack(spacing: 6) {
            iconImage(path, size: Tokens.Settings.appChipIcon)
            Text(name).lineLimit(1)
            if let folder {
                Button { actions.removeApp(path, folder) } label: {
                    PhosphorIcon(icon: .x, size: 11).foregroundStyle(.secondary).padding(2)
                }
                .buttonStyle(.plain)
                .help("Put \(name) back on the dock")
                .accessibilityLabel("Put \(name) back on the dock")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color(nsColor: .quaternaryLabelColor)))
        .contentShape(Rectangle())
        .draggable(path)
        .help(folder == nil ? "Drag into a folder" : "Drag to another folder, or back to the dock")
    }
}
