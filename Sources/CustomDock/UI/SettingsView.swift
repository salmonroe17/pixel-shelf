import SwiftUI

/// What the settings window can ask the app to do.
struct SettingsActions {
    var chooseIcon: (String) -> Void = { _ in }
    var resetIcon: (String) -> Void = { _ in }
    var setLaunchAtLogin: (Bool) -> Void = { _ in }
    var hideAppleDock: () -> Void = {}
    var restoreAppleDock: () -> Void = {}
    var setPreviews: (Bool) -> Void = { _ in }
    var setBadges: (Bool) -> Void = { _ in }
    var newFolder: () -> Void = {}
    var renameFolder: (String) -> Void = { _ in }
    var ungroup: (String) -> Void = { _ in }
    var addApp: (String) -> Void = { _ in }
    var removeApp: (String, String) -> Void = { _, _ in }
    var chooseFolderIcon: (String) -> Void = { _ in }
    var resetFolderIcon: (String) -> Void = { _ in }
    var editIcon: (String, @escaping (inout IconStyle) -> Void) -> Void = { _, _ in }
    var setLetters: (String) -> Void = { _ in }
}

/// The full-size plugin for SwiftUI's own state is missing without full Xcode, so a small object holds the refresh count.
final class SettingsTicker: ObservableObject {
    @Published private(set) var value = 0
    /// The icon whose style editor is open in the Icons section.
    @Published var editing: String?
    private var timer: Timer?

    init() {
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.value += 1 }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func bump() { value += 1 }
}

struct SettingsView: View {
    @ObservedObject var store: ConfigStore
    @ObservedObject var model: DockModel
    var actions: SettingsActions
    @Environment(\.colorScheme) private var scheme
    /// Re-reads things the system owns, such as permissions, every couple of seconds.
    @ObservedObject var ticker: SettingsTicker

    private var s: DockSettings { store.config.settings }
    private var palette: SettingsColors {
        SettingsColors(colors: ShelfColors.resolve(style: "slate", dark: scheme == .dark))
    }

    private func set(_ change: @escaping (inout DockSettings) -> Void) {
        store.update { change(&$0.settings) }
    }

    var body: some View {
        ScrollView { content }.background(palette.panel)
    }

    /// Everything in the window, without the scrolling. Also used for test pictures.
    var content: some View {
        VStack(alignment: .leading, spacing: Tokens.Settings.sectionSpacing) {
            look
            folders
            hover
            behaviour
            numbers
            appleDock
            extras
            icons
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.panel)
    }

    // MARK: Sections

    private var look: some View {
        section("Look", .palette) {
            row("Icon size") {
                ChipRow(options: sizeOptions.map { ("\(Int($0))", $0) }, selected: nearestSize, palette: palette) { v in
                    set { $0.iconSize = v }
                }
            }
            row("Pixelated icons") {
                PixelToggle(isOn: s.pixelated, palette: palette) { v in set { $0.pixelated = v } }
            }
            row("Black and white icons") {
                PixelToggle(isOn: s.monochrome, palette: palette) { v in set { $0.monochrome = v } }
            }
            row("Pixel size") {
                ChipRow(options: Tokens.Icon.allowedGrids.map { ("\($0)", $0) }, selected: s.pixelGrid, palette: palette) { v in
                    set { $0.pixelGrid = v }
                }
            }
            note("Pixel size is how many pixels each icon is drawn with. Fewer is chunkier.")
            row("Shelf colours") { EmptyView() }
            FlowLayout(spacing: 6) {
                ForEach(Palette.all, id: \.id) { p in swatch(p) }
            }
        }
    }

    private var folders: some View {
        section("Folders", .folder) {
            note("A folder is one tile with its own icon. Click it and a drawer of its apps rises from the dock. Open apps show a dot.")
            ForEach(store.groups, id: \.id) { group in
                VStack(alignment: .leading, spacing: 8) {
                    PixelLabel(text: group.name ?? "Folder", color: palette.text)
                    FlowLayout(spacing: 6) {
                        PixelChip(title: "Icon", palette: palette) { actions.chooseFolderIcon(group.name ?? "Folder") }
                        if model.customIconURL(named: group.name ?? "") != nil {
                            PixelChip(title: "Reset icon", palette: palette) { actions.resetFolderIcon(group.name ?? "") }
                        }
                        PixelChip(title: "Rename", palette: palette) { actions.renameFolder(group.id) }
                        PixelChip(title: "Ungroup", palette: palette) { actions.ungroup(group.id) }
                    }
                    FlowLayout(spacing: 6) {
                        ForEach(group.apps ?? [], id: \.self) { path in
                            HStack(spacing: 6) {
                                iconImage(path, size: 24)
                                PixelLabel(text: DockModel.displayName(path), px: 1, color: palette.text)
                                PhosphorIcon(icon: .x, size: 12).foregroundStyle(palette.text)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 5)
                            .background(PixelPlate().fill(palette.well))
                            .contentShape(Rectangle())
                            .onTapGesture { actions.removeApp(path, group.id) }
                            .help("Take \(DockModel.displayName(path)) out of this folder")
                        }
                        PixelChip(title: "Add app", palette: palette) { actions.addApp(group.id) }
                    }
                }
                .padding(10)
                .background(PixelPlate().stroke(palette.rim, lineWidth: Tokens.Settings.border))
            }
            PixelChip(title: "New folder", palette: palette) { actions.newFolder() }
        }
    }

    private func iconImage(_ path: String, size: CGFloat) -> some View {
        Group {
            if let image = model.fileIcon(path, grid: s.pixelGrid) {
                Image(decorative: image, scale: 1).interpolation(s.pixelated ? .none : .high).resizable().frame(width: size, height: size)
            }
        }
    }

    private var hover: some View {
        section("Hover", .zoom) {
            row("Growth") {
                ChipRow(options: [("Off", 1.0), ("Small", 1.35), ("Medium", 1.7), ("Large", 2.0)],
                        selected: nearest(s.magnification, in: [1.0, 1.35, 1.7, 2.0]), palette: palette) { v in
                    set { $0.magnification = v }
                }
            }
            row("Style") {
                ChipRow(options: [("Stepped", "stepped"), ("Smooth", "smooth")], selected: s.hoverStyle, palette: palette) { v in
                    set { $0.hoverStyle = v }
                }
            }
            note("Stepped keeps every pixel crisp. Smooth grows evenly but softens the art while it moves.")
        }
    }

    private var behaviour: some View {
        section("Behaviour", .monitor) {
            row("Show on") {
                ChipRow(options: [("Main display", "main"), ("All displays", "all")], selected: s.displays, palette: palette) { v in
                    set { $0.displays = v }
                }
            }
            row("Show dock") {
                PixelToggle(isOn: s.visible, palette: palette) { v in set { $0.visible = v } }
            }
            row("Height from bottom") {
                HStack(spacing: 10) {
                    PixelSlider(value: s.bottomOffset, range: 0...Double(Tokens.Shelf.maxBottomOffset),
                                step: Double(Tokens.Shelf.px), palette: palette) { v in set { $0.bottomOffset = v } }
                    PixelLabel(text: "\(Int(s.bottomOffset))", color: palette.text).frame(width: 36, alignment: .trailing)
                }
            }
            row("Hide when not in use") {
                PixelToggle(isOn: s.autoHide, palette: palette) { v in set { $0.autoHide = v } }
            }
            row("Trash") {
                PixelToggle(isOn: s.showTrash, palette: palette) { v in set { $0.showTrash = v } }
            }
            row("Open at login") {
                PixelToggle(isOn: LoginItem.isOn, palette: palette) { v in actions.setLaunchAtLogin(v); ticker.bump() }
            }
        }
    }

    private var numbers: some View {
        section("Memory", .memory) {
            row("Number under each icon") {
                PixelToggle(isOn: s.showMemory, palette: palette) { v in set { $0.showMemory = v } }
            }
            note("Each number is the app plus the helpers it started, refreshed every \(Int(Tokens.Memory.refresh)) seconds. "
                 + "Custom Dock itself is using \(DockModel.short(MemoryReader.ownFootprint())).")
        }
    }

    private var icons: some View {
        section("Icons", .image) {
            note("Pick a look for every app at once, then change any single app below. Automatic colour takes each app's own main colour.")
            row("Style for all apps") { EmptyView() }
            ChipRow(options: Tokens.Icon.styleNames.map { ($0.name, $0.id) }, selected: s.iconStyle, palette: palette) { v in
                set { $0.iconStyle = v }
            }
            if s.iconStyle != "original" {
                colorRow(selected: s.iconColor, autoTitle: "Automatic") { v in set { $0.iconColor = v ?? "auto" } }
            }
            ForEach(iconPaths, id: \.self) { path in
                let name = DockModel.displayName(path)
                let isApp = path.hasSuffix(".app")
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        iconImage(path, size: 32)
                        PixelLabel(text: name, color: palette.text)
                        Spacer(minLength: 8)
                        if model.replacementURL(for: path) != nil {
                            PixelChip(title: "Reset", palette: palette) { actions.resetIcon(path) }
                        }
                        PixelChip(title: "Replace", palette: palette) { actions.chooseIcon(path) }
                        if isApp {
                            PixelChip(title: "Style", selected: ticker.editing == path, palette: palette) {
                                ticker.editing = ticker.editing == path ? nil : path
                            }
                        }
                    }
                    if isApp, ticker.editing == path { styleEditor(name) }
                }
            }
        }
    }

    /// Style, colour and letters for one app. "Same as all" hands the choice back to the setting above.
    private func styleEditor(_ name: String) -> some View {
        let own = store.config.icons[name]
        let style = model.style(named: name)
        return VStack(alignment: .leading, spacing: 8) {
            ChipRow(options: [("Same as all", String?.none)] + Tokens.Icon.styleNames.map { ($0.name, Optional($0.id)) },
                    selected: own?.style, palette: palette) { v in
                actions.editIcon(name) { $0.style = v }
            }
            if style.style != "original" {
                colorRow(selected: own?.color, autoTitle: "Same as all") { v in actions.editIcon(name) { $0.color = v } }
            }
            if style.style == "letters" || style.style == "badge" {
                PixelChip(title: "Letters: \(style.text)", palette: palette) { actions.setLetters(name) }
            }
        }
        .padding(10)
        .background(PixelPlate().stroke(palette.rim, lineWidth: Tokens.Settings.border))
    }

    /// A row of colour squares. The first chip stands for "no colour chosen" and passes nil.
    private func colorRow(selected: String?, autoTitle: String, onSelect: @escaping (String?) -> Void) -> some View {
        let side = Tokens.Settings.colorSwatch
        return FlowLayout(spacing: 6) {
            PixelChip(title: autoTitle, selected: selected == nil || selected == "auto", palette: palette) { onSelect(nil) }
            if autoTitle != "Automatic" {
                PixelChip(title: "Automatic", selected: selected == "auto", palette: palette) { onSelect("auto") }
            }
            ForEach(Tokens.Icon.colors, id: \.hex) { c in
                PixelPlate().fill(RGB(hex: c.hex).color)
                    .frame(width: side + 8, height: side + 6)
                    .overlay(PixelPlate().stroke(selected == c.hex ? palette.text : palette.rim,
                                                 lineWidth: Tokens.Settings.border * (selected == c.hex ? 2 : 1)))
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect(c.hex) }
                    .help(c.name)
                    .accessibilityLabel(c.name)
                    .accessibilityAddTraits(.isButton)
            }
        }
    }

    private var appleDock: some View {
        section("Apple's Dock", .squaresFour) {
            if AppleDockControl.hiddenByUs {
                note("Apple's Dock is hidden. Its old settings are saved in a backup.")
                PixelChip(title: "Bring Apple's Dock back", palette: palette) { actions.restoreAppleDock(); ticker.bump() }
            } else {
                note("macOS does not let an app remove Apple's Dock, only hide it. Your current settings are backed up first, and one click here brings it back.")
                PixelChip(title: "Hide Apple's Dock", palette: palette) { actions.hideAppleDock(); ticker.bump() }
            }
        }
    }

    private var extras: some View {
        section("Windows and badges", .eye) {
            row("Window previews on hover") {
                PixelToggle(isOn: s.windowPreviews, palette: palette) { v in actions.setPreviews(v); ticker.bump() }
            }
            if s.windowPreviews {
                note(Permissions.screenRecording
                     ? "Screen Recording is allowed."
                     : "Waiting for Screen Recording in System Settings, Privacy and Security. Custom Dock may need a restart after you allow it.")
            }
            row("Notification badges") {
                PixelToggle(isOn: s.badges, palette: palette) { v in actions.setBadges(v); ticker.bump() }
            }
            if s.badges {
                note(Permissions.accessibility
                     ? "Accessibility is allowed. Right-click menus also list each app's windows."
                     : "Waiting for Accessibility in System Settings, Privacy and Security.")
            }
        }
    }

    // MARK: Pieces

    private func section(_ title: String, _ icon: Phosphor, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Settings.rowSpacing) {
            HStack(spacing: 8) {
                PhosphorIcon(icon: icon, size: 20).foregroundStyle(palette.rim)
                PixelLabel(text: title, px: Tokens.Settings.headingPx, color: palette.text)
            }
            Rectangle().fill(palette.rim).frame(height: Tokens.Settings.border)
            content()
        }
        .id("\(title)\(ticker.value)")
    }

    private func row(_ label: String, @ViewBuilder control: () -> some View) -> some View {
        HStack(alignment: .center, spacing: 12) {
            PixelLabel(text: label, color: palette.text)
            Spacer(minLength: 8)
            control()
        }
    }

    private func note(_ text: String) -> some View {
        PixelParagraph(text: text, color: palette.text.opacity(0.7), width: Tokens.Settings.width - 60)
    }

    private func swatch(_ p: Palette) -> some View {
        let c = ShelfColors.resolve(style: p.id, dark: scheme == .dark)
        let selected = s.shelfStyle == p.id
        return VStack(spacing: 0) {
            Rectangle().fill(c.top.color).frame(height: 12)
            Rectangle().fill(c.lip.color).frame(height: 3)
            Rectangle().fill(c.front.color).frame(height: 9)
        }
        .frame(width: 42)
        .padding(3)
        .background(PixelPlate().fill(selected ? palette.text : palette.well))
        .contentShape(Rectangle())
        .onTapGesture { set { $0.shelfStyle = p.id } }
        .help(p.name)
        .accessibilityLabel(p.name)
    }

    private var sizeOptions: [Double] {
        let step = Double(s.pixelGrid) / 2
        return stride(from: step, through: 96, by: step).filter { $0 >= 24 }
    }

    private var nearestSize: Double { nearest(s.iconSize, in: sizeOptions) }

    private func nearest(_ value: Double, in options: [Double]) -> Double {
        options.min { abs($0 - value) < abs($1 - value) } ?? value
    }

    private var iconPaths: [String] {
        var paths: [String] = []
        for item in store.config.items {
            if let path = item.path { paths.append(path) }
            paths += item.apps ?? []
        }
        return paths + store.config.folders.map(\.expandedPath)
    }
}
