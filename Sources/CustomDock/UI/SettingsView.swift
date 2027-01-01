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
    /// Sorts the apps on the dock into suggested folders.
    var autoArrange: () -> Void = {}
    var renameFolder: (String) -> Void = { _ in }
    var ungroup: (String) -> Void = { _ in }
    /// Moves a folder one place earlier (-1) or later (+1) among the folders.
    var moveFolder: (String, Int) -> Void = { _, _ in }
    var addApp: (String) -> Void = { _ in }
    var removeApp: (String, String) -> Void = { _, _ in }
    var moveApp: (String, String?) -> Void = { _, _ in }
    var chooseFolderIcon: (String) -> Void = { _ in }
    var resetFolderIcon: (String) -> Void = { _ in }
    var editIcon: (String, @escaping (inout IconStyle) -> Void) -> Void = { _, _ in }
    var setLetters: (String) -> Void = { _ in }
    /// Asks for the date of "birthday" or "anniversary".
    var setDay: (String) -> Void = { _ in }
    /// Settings edits a draft. These say whether it differs from what the dock uses, and apply or drop it.
    var hasChanges: () -> Bool = { false }
    var apply: () -> Void = {}
    var discard: () -> Void = {}
}

enum SettingsTab: String, CaseIterable {
    case general = "General", appearance = "Appearance", folders = "Folders", icons = "Icons", advanced = "Advanced", versions = "Versions"

    var icon: Phosphor {
        switch self {
        case .general: return .gear
        case .appearance: return .palette
        case .folders: return .folder
        case .icons: return .image
        case .advanced: return .eye
        case .versions: return .history
        }
    }
}

/// The window's own state. SwiftUI's built-in state needs full Xcode to compile, so a small object holds it.
final class SettingsTicker: ObservableObject {
    /// Counts up every couple of seconds so things the system owns, such as permissions, are read again.
    @Published private(set) var value = 0
    @Published var tab: SettingsTab = .general
    /// The icon whose style editor is open on the Icons tab.
    @Published var editing: String?
    /// The icons ticked on the Icons tab, to be styled together.
    @Published var picked = Set<String>()
    /// Where an app being dragged on the Folders tab would land: a folder's id, or "dock".
    @Published var dropTarget: String?
    /// The folders whose contents are showing on the Folders tab.
    @Published var openFolders = Set<String>()
    /// Pointer state of the small dock at the top of the window.
    let preview = PanelState()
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
    @Environment(\.colorScheme) var scheme
    @ObservedObject var ticker: SettingsTicker

    var s: DockSettings { store.config.settings }

    func set(_ change: @escaping (inout DockSettings) -> Void) {
        store.update { change(&$0.settings) }
    }

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Divider()
            preview
            Divider()
            ScrollView { content }
            Divider()
            applyBar
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    /// The dock as it would look with the choices in this window, shrunk to fit. Moving the pointer over it shows the hover.
    var preview: some View {
        let panel = ticker.preview
        let m = model.metrics(maxWidth: panel.maxWidth, scale: panel.scale)
        let k = min(1, (Tokens.Settings.width - Tokens.Settings.pad * 2) / max(1, m.panelWidth))
        return DockView(model: model, panel: panel)
            .frame(width: m.panelWidth, height: m.panelHeight)
            .scaleEffect(k)
            .frame(width: m.panelWidth * k, height: m.panelHeight * k)
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let p):
                    panel.mouseX = p.x / k
                    panel.strength = 1
                case .ended:
                    panel.mouseX = nil
                    panel.strength = 0
                }
                panel.changed()
            }
            .padding(.vertical, Tokens.Settings.previewPad)
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Preview of the dock with these settings")
    }

    /// Nothing in the window changes the dock until Apply is pressed.
    var applyBar: some View {
        let changed = actions.hasChanges()
        return HStack(spacing: 10) {
            if changed { caption("You have changes that are not applied yet.") }
            Spacer(minLength: 8)
            Button("Discard") { actions.discard() }
                .disabled(!changed)
                .keyboardShortcut(.cancelAction)
            Button("Apply") { actions.apply() }
                .buttonStyle(.borderedProminent)
                .disabled(!changed)
                .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, Tokens.Settings.pad)
        .padding(.vertical, 10)
    }

    var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(SettingsTab.allCases, id: \.self) { tab in
                let selected = ticker.tab == tab
                Button { ticker.tab = tab } label: {
                    VStack(spacing: 3) {
                        PhosphorIcon(icon: tab.icon, size: Tokens.Settings.tabIcon)
                        Text(tab.rawValue).font(.system(size: 11, weight: selected ? .semibold : .regular))
                    }
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                    .frame(width: Tokens.Settings.tabWidth)
                    .padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Color.accentColor.opacity(0.14) : .clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
    }

    /// The chosen tab's contents, without the scrolling. Also used for test pictures.
    var content: some View {
        VStack(alignment: .leading, spacing: Tokens.Settings.cardSpacing) {
            switch ticker.tab {
            case .general: general
            case .appearance: appearance
            case .folders: folders
            case .icons: icons
            case .advanced: advanced
            case .versions: versions
            }
        }
        .padding(Tokens.Settings.pad)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: Shared pieces

    /// A titled box of rows.
    func card(_ title: String? = nil, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title).font(.system(size: 13, weight: .semibold)).padding(.leading, 2)
            }
            VStack(alignment: .leading, spacing: 0) { content() }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: Tokens.Settings.cardRadius).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: Tokens.Settings.cardRadius).stroke(Color(nsColor: .separatorColor)))
        }
    }

    func row(_ label: String, note: String? = nil, @ViewBuilder control: () -> some View) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                if let note { caption(note) }
            }
            Spacer(minLength: 12)
            control()
        }
        .padding(.horizontal, Tokens.Settings.rowPadX)
        .padding(.vertical, Tokens.Settings.rowPadY)
    }

    /// Content that takes a whole line inside a card.
    func block(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Tokens.Settings.rowPadX)
            .padding(.vertical, Tokens.Settings.rowPadY)
    }

    var line: some View { Divider().padding(.leading, Tokens.Settings.rowPadX) }

    func caption(_ text: String) -> some View {
        Text(text).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    func toggle(_ isOn: Bool, _ change: @escaping (Bool) -> Void) -> some View {
        Toggle("", isOn: Binding(get: { isOn }, set: change)).toggleStyle(.switch).labelsHidden()
    }

    /// One choice out of a few, side by side. Used in place of a dropdown.
    func choice<V: Hashable>(_ options: [(String, V)], _ selected: V, _ onSelect: @escaping (V) -> Void) -> some View {
        Picker("", selection: Binding(get: { selected }, set: onSelect)) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in Text(option.0).tag(option.1) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
    }

    func iconImage(_ path: String, size: CGFloat) -> some View {
        Group {
            if let image = model.fileIcon(path, grid: s.pixelGrid) {
                Image(decorative: image, scale: 1).interpolation(s.pixelated ? .none : .high).resizable()
            } else {
                Color.clear
            }
        }
        .frame(width: size, height: size)
    }

    /// Colour circles. `nil` means no colour was chosen here.
    func colorRow(selected: String?, noneTitle: String, onSelect: @escaping (String?) -> Void) -> some View {
        let side = Tokens.Settings.colorSwatch
        return FlowLayout(spacing: 8) {
            Button(noneTitle) { onSelect(nil) }
                .buttonStyle(.bordered)
                .tint(selected == nil || (selected == "auto" && noneTitle == "Automatic") ? Color.accentColor : nil)
            if noneTitle != "Automatic" {
                Button("Automatic") { onSelect("auto") }.buttonStyle(.bordered).tint(selected == "auto" ? Color.accentColor : nil)
            }
            colorCircles(selected: selected) { onSelect($0) }
        }
    }

    /// One circle per colour, the chosen one ringed.
    func colorCircles(selected: String?, onSelect: @escaping (String) -> Void) -> some View {
        let side = Tokens.Settings.colorSwatch
        return HStack(spacing: 8) {
            ForEach(Tokens.Icon.colors, id: \.hex) { c in
                Button { onSelect(c.hex) } label: {
                    Circle().fill(RGB(hex: c.hex).color)
                        .frame(width: side, height: side)
                        .overlay(Circle().stroke(Color(nsColor: .separatorColor)))
                        .padding(3)
                        .overlay(Circle().stroke(Color.accentColor, lineWidth: selected == c.hex ? 2 : 0))
                }
                .buttonStyle(.plain)
                .help(c.name)
                .accessibilityLabel(c.name)
            }
        }
    }

    func nearest(_ value: Double, in options: [Double]) -> Double {
        options.min { abs($0 - value) < abs($1 - value) } ?? value
    }
}
