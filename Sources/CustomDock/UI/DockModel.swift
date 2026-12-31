import AppKit
import Combine

struct Tile: Identifiable, Equatable {
    enum Kind: Equatable { case app, group, divider, folder, trash }
    var id: String
    var kind: Kind
    var name: String
    var path: String?
    var members: [String] = []
    var pinned: Bool = true
    var pid: pid_t?
    var running: Bool = false
}

/// What every dock window shows: the tiles, their icons and their numbers.
final class DockModel: ObservableObject {
    let store: ConfigStore
    let running: RunningApps
    @Published private(set) var tiles: [Tile] = []
    @Published var memory: [pid_t: UInt64] = [:]
    /// Custom Dock's own footprint, refreshed with the per-app numbers.
    @Published var ownMemory: UInt64 = 0
    @Published var badges: [String: String] = [:]
    @Published var trashFull = false
    @Published private(set) var iconVersion = 0
    private var iconCache: [String: CGImage] = [:]
    private var scaledCache: [String: CGImage] = [:]
    private var bag = Set<AnyCancellable>()

    var settings: DockSettings { store.config.settings }
    var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    init(store: ConfigStore, running: RunningApps) {
        self.store = store
        self.running = running
        store.$config.combineLatest(running.$apps)
            .sink { [weak self] config, apps in self?.rebuild(config: config, apps: apps) }
            .store(in: &bag)
    }

    private func rebuild(config: DockConfig, apps: [RunningApp]) {
        var result: [Tile] = []
        var shown = Set<String>()
        for item in config.items {
            switch item.kind {
            case .app:
                guard let path = item.path else { continue }
                let app = apps.first { $0.path == path }
                shown.insert(path)
                result.append(Tile(id: item.id, kind: .app, name: Self.displayName(path), path: path,
                                   pid: app?.pid, running: app != nil))
            case .group:
                let members = item.apps ?? []
                members.forEach { shown.insert($0) }
                result.append(Tile(id: item.id, kind: .group, name: item.name ?? "Group", members: members,
                                   running: members.contains { m in apps.contains { $0.path == m } }))
            case .divider:
                result.append(Tile(id: item.id, kind: .divider, name: ""))
            }
        }
        for app in apps where !shown.contains(app.path) {
            result.append(Tile(id: "run:" + app.path, kind: .app, name: app.name, path: app.path,
                               pinned: false, pid: app.pid, running: true))
        }
        let folders = config.folders.map {
            Tile(id: $0.id, kind: .folder, name: Self.displayName($0.expandedPath), path: $0.expandedPath)
        }
        if !folders.isEmpty || config.settings.showTrash {
            result.append(Tile(id: "sys:divider", kind: .divider, name: "", pinned: false))
        }
        result += folders
        if config.settings.showTrash {
            result.append(Tile(id: "sys:trash", kind: .trash, name: "Trash"))
        }
        if result != tiles { tiles = result }
    }

    static func displayName(_ path: String) -> String {
        let name = FileManager.default.displayName(atPath: path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }

    func metrics(maxWidth: CGFloat, scale: CGFloat, tiles: [Tile]? = nil) -> DockMetrics {
        let list = tiles ?? self.tiles
        let dividers = list.filter { $0.kind == .divider }.count
        return DockMetrics.make(settings: settings, icons: list.count - dividers, dividers: dividers,
                                maxWidth: maxWidth, scale: scale, reduceMotion: reduceMotion)
    }

    // MARK: Icons

    func clearIcons() {
        iconCache.removeAll()
        scaledCache.removeAll()
        iconVersion += 1
    }

    func icon(for tile: Tile, colors: ShelfColors) -> CGImage? {
        let grid = settings.pixelGrid
        switch tile.kind {
        case .divider: return nil
        case .trash:
            return cached("\(grid)|trash|\(trashFull)") {
                let name = self.trashFull ? NSImage.trashFullName : NSImage.trashEmptyName
                return NSImage(named: name).flatMap { PixelIcon.pixelate($0, grid: grid) }
            }
        case .group:
            let key = "\(grid)|group|\(settings.shelfStyle)|\(colors.panel.r)|\(tile.members.joined(separator: "|"))"
            return cached(key) {
                let small = max(8, grid / 2 - 3)
                let members = tile.members.prefix(4).compactMap { self.fileIcon($0, grid: small) }
                return PixelIcon.groupIcon(members: members, grid: grid, plate: colors.panel, rim: colors.panelRim)
            }
        case .app, .folder:
            guard let path = tile.path else { return nil }
            return fileIcon(path, grid: grid)
        }
    }

    /// The pixel icon for any file, or its replacement image if one was set.
    func fileIcon(_ path: String, grid: Int) -> CGImage? {
        cached("\(grid)|\(path)") {
            if let url = self.replacementURL(for: path), let image = PixelIcon.load(url) { return image }
            return PixelIcon.pixelate(NSWorkspace.shared.icon(forFile: path), grid: grid)
        }
    }

    /// The same picture enlarged to exactly `side` screen pixels with hard edges, so drawing it needs no scaling at all.
    func enlarged(_ image: CGImage, side: Int) -> CGImage {
        guard side > image.width, side <= 512 else { return image }
        let key = "\(UInt(bitPattern: Unmanaged.passUnretained(image).toOpaque().hashValue))|\(side)"
        if let hit = scaledCache[key] { return hit }
        guard let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        ctx.interpolationQuality = .none
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        guard let result = ctx.makeImage() else { return image }
        if scaledCache.count > 600 { scaledCache.removeAll() }
        scaledCache[key] = result
        return result
    }

    /// A replacement is a PNG in the icons folder named after the app, for example "Spotify.png".
    func replacementURL(for path: String) -> URL? {
        let url = store.iconsDir.appendingPathComponent(Self.displayName(path) + ".png")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private func cached(_ key: String, _ make: () -> CGImage?) -> CGImage? {
        if let hit = iconCache[key] { return hit }
        let image = make()
        if let image { iconCache[key] = image }
        return image
    }

    // MARK: Numbers

    func memoryText(for tile: Tile) -> String? {
        guard settings.showMemory else { return nil }
        var bytes: UInt64 = 0
        switch tile.kind {
        case .app:
            guard let pid = tile.pid else { return nil }
            bytes = memory[pid] ?? 0
        case .group:
            for member in tile.members {
                if let app = running.app(atPath: member) { bytes += memory[app.pid] ?? 0 }
            }
        default: return nil
        }
        return bytes > 0 ? Self.short(bytes) : nil
    }

    /// "850M" or "1.2G".
    static func short(_ bytes: UInt64) -> String {
        let mb = Double(bytes) / 1_048_576
        if mb < 1000 { return "\(Int(mb.rounded()))M" }
        return String(format: "%.1fG", mb / 1024)
    }
}
