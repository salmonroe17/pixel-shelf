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
}

/// The full-size plugin for SwiftUI's own state is missing without full Xcode, so a small object holds the refresh count.
final class SettingsTicker: ObservableObject {
    @Published private(set) var value = 0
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
            row("Pixel size") {
                ChipRow(options: Tokens.Icon.allowedGrids.map { ("\($0)", $0) }, selected: s.pixelGrid, palette: palette) { v in
                    set { $0.pixelGrid = v }
                }
            }
            note("Pixel size is how many pixels each icon is drawn with. Fewer is chunkier.")
            row("Shelf") { EmptyView() }
            FlowLayout(spacing: 6) {
                ForEach(Palette.all, id: \.id) { p in swatch(p) }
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
            note("Replace any icon with your own PNG. Small pixel art works best.")
            ForEach(iconPaths, id: \.self) { path in
                HStack(spacing: 10) {
                    if let image = model.fileIcon(path, grid: s.pixelGrid) {
                        Image(decorative: image, scale: 1).interpolation(.none).resizable().frame(width: 32, height: 32)
                    }
                    PixelLabel(text: DockModel.displayName(path), color: palette.text)
                    Spacer(minLength: 8)
                    if model.replacementURL(for: path) != nil {
                        PixelChip(title: "Reset", palette: palette) { actions.resetIcon(path) }
                    }
                    PixelChip(title: "Replace", palette: palette) { actions.chooseIcon(path) }
                }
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
        Text(text).font(.system(size: 11)).foregroundStyle(palette.text.opacity(0.7))
            .fixedSize(horizontal: false, vertical: true)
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
