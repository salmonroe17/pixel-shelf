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

struct DockSettings: Codable, Equatable {
    var iconSize: Double = 48
    var magnification: Double = 1.7
    var hoverStyle: String = "stepped"
    var pixelGrid: Int = 32
    var shelfStyle: String = "slate"
    var showMemory: Bool = false
    var showTrash: Bool = true
    var displays: String = "main"
    var autoHide: Bool = false
    var windowPreviews: Bool = false
    var badges: Bool = false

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
        showTrash = try c.decodeIfPresent(Bool.self, forKey: .showTrash) ?? d.showTrash
        displays = try c.decodeIfPresent(String.self, forKey: .displays) ?? d.displays
        autoHide = try c.decodeIfPresent(Bool.self, forKey: .autoHide) ?? d.autoHide
        windowPreviews = try c.decodeIfPresent(Bool.self, forKey: .windowPreviews) ?? d.windowPreviews
        badges = try c.decodeIfPresent(Bool.self, forKey: .badges) ?? d.badges
        if !Tokens.Icon.allowedGrids.contains(pixelGrid) { pixelGrid = d.pixelGrid }
        magnification = min(max(magnification, 1), 2.5)
        iconSize = min(max(iconSize, 24), 96)
    }
}

struct DockConfig: Codable, Equatable {
    var version: Int = 1
    var items: [DockItem] = []
    var folders: [DockFolder] = []
    var settings = DockSettings()

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        items = try c.decodeIfPresent([DockItem].self, forKey: .items) ?? []
        folders = try c.decodeIfPresent([DockFolder].self, forKey: .folders) ?? []
        settings = try c.decodeIfPresent(DockSettings.self, forKey: .settings) ?? DockSettings()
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
