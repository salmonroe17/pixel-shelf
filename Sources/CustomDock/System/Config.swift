import Foundation

struct DockItem: Codable, Identifiable, Equatable {
    enum Kind: String, Codable { case app, group, divider }
    var id: String = UUID().uuidString
    var kind: Kind
    var path: String?
    var name: String?
    var apps: [String]?

    init(kind: Kind, path: String? = nil, name: String? = nil, apps: [String]? = nil) {
        self.kind = kind; self.path = path; self.name = name; self.apps = apps
    }

    // Ids are made fresh on load so the file stays easy to edit by hand.
    enum CodingKeys: String, CodingKey { case kind = "type", path, name, apps }
}

struct DockFolder: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var path: String
    var sort: String = "name"

    init(path: String, sort: String = "name") { self.path = path; self.sort = sort }

    enum CodingKeys: String, CodingKey { case path, sort }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        path = try c.decode(String.self, forKey: .path)
        sort = try c.decodeIfPresent(String.self, forKey: .sort) ?? "name"
    }

    var expandedPath: String { (path as NSString).expandingTildeInPath }
}

/// How one icon is drawn. Anything left out follows the setting for all apps.
struct IconStyle: Codable, Equatable {
    /// "original", "tint", "letters" or "badge" (letters with a small icon). A folder of apps can also be
    /// "apps", "nine" or "first": four of its apps, nine of them, or only the first.
    var style: String?
    /// A colour like "#ff5fa8", or "auto" to take it from the app's own icon.
    var color: String?
    /// The two letters shown by the letter styles.
    var text: String?

    var isEmpty: Bool { style == nil && color == nil && text == nil }
    static let styles = ["original", "tint", "letters", "badge"]
}

struct DockSettings: Codable, Equatable {
    var iconSize: Double = 48
    var magnification: Double = 1.7
    var hoverStyle: String = "smooth"
    var pixelGrid: Int = 32
    var shelfStyle: String = "slate"
    var showMemory: Bool = false
    /// The number at the right end of the shelf: "own" is Pixel Shelf's memory, "mac" is used out of total for the whole Mac, "both" shows the two.
    var memoryEnd: String = "own"
    var showTrash: Bool = true
    var displays: String = "main"
    var autoHide: Bool = false
    var windowPreviews: Bool = false
    var badges: Bool = false
    /// How a badge is drawn: "number" shows the count, "dot" only a red circle.
    var badgeStyle: String = "number"
    /// Folders open when the pointer rests on them and close when it leaves.
    var hoverFolders: Bool = true
    /// Force Quit asks "are you sure" first.
    var confirmForceQuit: Bool = true
    /// Off hides the dock completely until it is switched back on from the menu bar item.
    var visible: Bool = true
    var pixelated: Bool = true
    var monochrome: Bool = false
    /// How far the shelf sits above the bottom of the screen, in points.
    var bottomOffset: Double = 0
    /// The icon style and colour used for every app that has no style of its own.
    var iconStyle: String = "original"
    var iconColor: String = "auto"
    /// Icons take the colours of the shelf's design: "off", "one" colour for all, or a "mix" that alternates.
    var iconSeason: String = "off"
    /// "slow", "normal", "fast" or "instant".
    var hideSpeed: String = "normal"
    /// How fast it comes back. Same choices as `hideSpeed`.
    var showSpeed: String = "normal"
    /// Colours of the memory numbers, by size.
    var memoryColorK: String = Tokens.Tiny.small
    var memoryColorM: String = Tokens.Tiny.medium
    var memoryColorG: String = Tokens.Tiny.large
    /// "manual" uses `shelfStyle`. "auto" picks a design from the date.
    var designMode: String = "manual"
    /// "none", "short" or "long": the pause before an auto-hiding dock starts to hide.
    var hideWait: String = "none"
    /// The app's name above the icon under the pointer.
    var showLabels: Bool = true
    /// Fade out while sliding away, and fade in while sliding back.
    var fadeOnHide: Bool = false
    var fadeOnShow: Bool = false
    /// Animated effects on designs that have them.
    var effects: Bool = true
    /// "MM-DD", or empty when not set.
    var birthday: String = ""
    var anniversary: String = ""
    /// Holidays that do not change the shelf, by id.
    var holidaysOff: [String] = Occasions.startOff
    /// A tiny mark on the shelf that names the day when the pointer rests on it.
    var showDayMark: Bool = true

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = DockSettings()
        iconSize = try c.decodeIfPresent(Double.self, forKey: .iconSize) ?? d.iconSize
        magnification = try c.decodeIfPresent(Double.self, forKey: .magnification) ?? d.magnification
        hoverStyle = try c.decodeIfPresent(String.self, forKey: .hoverStyle) ?? d.hoverStyle
        pixelGrid = try c.decodeIfPresent(Int.self, forKey: .pixelGrid) ?? d.pixelGrid
        shelfStyle = try c.decodeIfPresent(String.self, forKey: .shelfStyle) ?? d.shelfStyle
        showMemory = try c.decodeIfPresent(Bool.self, forKey: .showMemory) ?? d.showMemory
        memoryEnd = try c.decodeIfPresent(String.self, forKey: .memoryEnd) ?? d.memoryEnd
        showTrash = try c.decodeIfPresent(Bool.self, forKey: .showTrash) ?? d.showTrash
        displays = try c.decodeIfPresent(String.self, forKey: .displays) ?? d.displays
        autoHide = try c.decodeIfPresent(Bool.self, forKey: .autoHide) ?? d.autoHide
        windowPreviews = try c.decodeIfPresent(Bool.self, forKey: .windowPreviews) ?? d.windowPreviews
        badges = try c.decodeIfPresent(Bool.self, forKey: .badges) ?? d.badges
        badgeStyle = try c.decodeIfPresent(String.self, forKey: .badgeStyle) ?? d.badgeStyle
        hoverFolders = try c.decodeIfPresent(Bool.self, forKey: .hoverFolders) ?? d.hoverFolders
        confirmForceQuit = try c.decodeIfPresent(Bool.self, forKey: .confirmForceQuit) ?? d.confirmForceQuit
        visible = try c.decodeIfPresent(Bool.self, forKey: .visible) ?? d.visible
        pixelated = try c.decodeIfPresent(Bool.self, forKey: .pixelated) ?? d.pixelated
        monochrome = try c.decodeIfPresent(Bool.self, forKey: .monochrome) ?? d.monochrome
        bottomOffset = min(max(try c.decodeIfPresent(Double.self, forKey: .bottomOffset) ?? d.bottomOffset, 0), Double(Tokens.Shelf.maxBottomOffset))
        iconStyle = try c.decodeIfPresent(String.self, forKey: .iconStyle) ?? d.iconStyle
        iconColor = try c.decodeIfPresent(String.self, forKey: .iconColor) ?? d.iconColor
        iconSeason = try c.decodeIfPresent(String.self, forKey: .iconSeason) ?? d.iconSeason
        if !SeasonColors.modes.contains(where: { $0.id == iconSeason }) { iconSeason = d.iconSeason }
        if !IconStyle.styles.contains(iconStyle) { iconStyle = d.iconStyle }
        hideSpeed = try c.decodeIfPresent(String.self, forKey: .hideSpeed) ?? d.hideSpeed
        memoryColorK = try c.decodeIfPresent(String.self, forKey: .memoryColorK) ?? d.memoryColorK
        memoryColorM = try c.decodeIfPresent(String.self, forKey: .memoryColorM) ?? d.memoryColorM
        memoryColorG = try c.decodeIfPresent(String.self, forKey: .memoryColorG) ?? d.memoryColorG
        designMode = try c.decodeIfPresent(String.self, forKey: .designMode) == "auto" ? "auto" : "manual"
        effects = try c.decodeIfPresent(Bool.self, forKey: .effects) ?? d.effects
        hideWait = try c.decodeIfPresent(String.self, forKey: .hideWait) ?? d.hideWait
        if Tokens.Motion.hideWaits[hideWait] == nil { hideWait = d.hideWait }
        showLabels = try c.decodeIfPresent(Bool.self, forKey: .showLabels) ?? d.showLabels
        fadeOnHide = try c.decodeIfPresent(Bool.self, forKey: .fadeOnHide) ?? d.fadeOnHide
        fadeOnShow = try c.decodeIfPresent(Bool.self, forKey: .fadeOnShow) ?? d.fadeOnShow
        birthday = try c.decodeIfPresent(String.self, forKey: .birthday) ?? d.birthday
        anniversary = try c.decodeIfPresent(String.self, forKey: .anniversary) ?? d.anniversary
        holidaysOff = try c.decodeIfPresent([String].self, forKey: .holidaysOff) ?? d.holidaysOff
        showDayMark = try c.decodeIfPresent(Bool.self, forKey: .showDayMark) ?? d.showDayMark
        if !Tokens.Motion.hideSpeeds.contains(where: { $0.id == hideSpeed }) { hideSpeed = d.hideSpeed }
        // Files from before the two speeds were split use the one speed for both.
        showSpeed = try c.decodeIfPresent(String.self, forKey: .showSpeed) ?? hideSpeed
        if !Tokens.Motion.hideSpeeds.contains(where: { $0.id == showSpeed }) { showSpeed = d.showSpeed }
        if !Tokens.Icon.allowedGrids.contains(pixelGrid) { pixelGrid = d.pixelGrid }
        magnification = min(max(magnification, 1), 2.5)
        iconSize = min(max(iconSize, 24), 96)
    }
}

struct DockConfig: Codable, Equatable {
    var version: Int = 2
    var items: [DockItem] = []
    var folders: [DockFolder] = []
    /// Per-icon styles, keyed by the app or folder name as the dock shows it.
    var icons: [String: IconStyle] = [:]
    var settings = DockSettings()

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        items = try c.decodeIfPresent([DockItem].self, forKey: .items) ?? []
        folders = try c.decodeIfPresent([DockFolder].self, forKey: .folders) ?? []
        icons = try c.decodeIfPresent([String: IconStyle].self, forKey: .icons) ?? [:]
        settings = try c.decodeIfPresent(DockSettings.self, forKey: .settings) ?? DockSettings()
        if version < 2 {
            // Version 2 made smooth hover the default. Files saved before that had stepped written into them.
            settings.hoverStyle = "smooth"
            version = 2
        }
    }
}

/// Loads and saves the editable JSON config.
final class ConfigStore: ObservableObject {
    @Published private(set) var config = DockConfig()
    let dir: URL
    /// Off for snapshots, so a test picture never changes the saved file.
    var persists = true
    var fileURL: URL { dir.appendingPathComponent("config.json") }
    var iconsDir: URL { dir.appendingPathComponent("icons") }
    var backupsDir: URL { dir.appendingPathComponent("backups") }

    init() {
        if let override = ProcessInfo.processInfo.environment["CUSTOMDOCK_HOME"] {
            dir = URL(fileURLWithPath: override)
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            dir = base.appendingPathComponent("CustomDock")
        }
        try? FileManager.default.createDirectory(at: iconsDir, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            _ = reload()
        } else {
            config = Self.firstRunConfig()
            save()
        }
    }

    /// A copy that is never saved. Settings edits one of these until Apply is pressed.
    init(draftOf other: ConfigStore) {
        dir = other.dir
        persists = false
        config = other.config
    }

    /// Swaps in a whole config, and saves it if this store saves.
    func replace(with new: DockConfig) {
        guard new != config else { return }
        config = new
        save()
    }

    /// Returns an error message when the file cannot be read. The old config stays in use then.
    @discardableResult
    func reload() -> String? {
        do {
            let data = try Data(contentsOf: fileURL)
            config = try JSONDecoder().decode(DockConfig.self, from: data)
            return nil
        } catch let error as DecodingError {
            return Self.describe(error)
        } catch {
            return error.localizedDescription
        }
    }

    func update(_ change: (inout DockConfig) -> Void) {
        var copy = config
        change(&copy)
        guard copy != config else { return }
        config = copy
        save()
    }

    func save() {
        guard persists else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(config) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func describe(_ error: DecodingError) -> String {
        switch error {
        case .dataCorrupted(let c): return "The file is not valid JSON. \(c.debugDescription)"
        case .keyNotFound(let k, let c): return "Missing \"\(k.stringValue)\" at \(path(c))."
        case .typeMismatch(_, let c), .valueNotFound(_, let c): return "Wrong kind of value at \(path(c))."
        @unknown default: return "The file could not be read."
        }
    }

    private static func path(_ c: DecodingError.Context) -> String {
        c.codingPath.map { $0.intValue.map { "item \($0 + 1)" } ?? $0.stringValue }.joined(separator: ", ")
    }

    private static func firstRunConfig() -> DockConfig {
        var config = DockConfig()
        let imported = AppleDockReader.read()
        var apps = imported.apps
        let finder = "/System/Library/CoreServices/Finder.app"
        if !apps.contains(finder) { apps.insert(finder, at: 0) }
        if apps.count == 1 {
            apps += ["/System/Applications/System Settings.app", "/System/Applications/Utilities/Terminal.app"]
        }
        config.items = apps.map { DockItem(kind: .app, path: $0) }
        let home = NSHomeDirectory()
        config.folders = imported.folders.map { path in
            let short = path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
            return DockFolder(path: short, sort: path.hasSuffix("/Downloads") ? "date" : "name")
        }
        return config
    }
}
