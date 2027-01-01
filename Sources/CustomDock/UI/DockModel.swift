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
    /// Pixel Shelf's own footprint, refreshed with the per-app numbers.
    @Published var ownMemory: UInt64 = 0
    /// Memory in use on the whole Mac, and how much it has.
    @Published var systemMemory: (used: UInt64, total: UInt64)?
    @Published var badges: [String: String] = [:]

    /// The badge to draw on a tile, or nil. A folder adds up the apps inside it. An empty string means a badge with no count.
    func badge(for tile: Tile) -> String? {
        guard settings.badges else { return nil }
        switch tile.kind {
        case .app: return tile.path.flatMap { badges[$0] }
        case .group: return Self.total(tile.members.compactMap { badges[$0] })
        default: return nil
        }
    }

    /// Adds up badge texts. Ones that are not numbers, such as a bare dot, count as a badge without a number.
    static func total(_ texts: [String]) -> String? {
        guard !texts.isEmpty else { return nil }
        let sum = texts.compactMap { Int($0.filter(\.isNumber)) }.reduce(0, +)
        return sum > 0 ? String(sum) : ""
    }
    @Published var trashFull = false
    @Published private(set) var iconVersion = 0
    private var iconCache: [String: CGImage] = [:]
    private var scaledCache: [String: CGImage] = [:]
    /// The gallery in Settings draws off the main thread, so both caches are only touched while holding this. Recursive: a folder's icon asks for its apps' icons.
    private let cacheLock = NSRecursiveLock()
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
        for app in apps where !shown.contains(app.path) && showsUnpinned {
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
        // Places from the left, so a mix of colours alternates. An app in a folder counts on from the folder's place.
        var places: [String: Int] = [:]
        for (i, tile) in tiles.filter({ $0.kind != .divider }).enumerated() {
            places[tile.name] = i
            for (j, member) in tile.members.enumerated() { places[Self.displayName(member)] = i + j }
        }
        seats = places
    }

    private var seats: [String: Int] = [:]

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
        cacheLock.lock(); defer { cacheLock.unlock() }
        iconCache.removeAll()
        scaledCache.removeAll()
        iconVersion += 1
    }

    /// Part of every cache key, so a change of look never shows a stale picture.
    private var look: String {
        let s = settings
        return "\(s.pixelGrid)|\(s.pixelated ? "p" : "s")|\(s.monochrome ? "m" : "c")|\(s.iconStyle)|\(s.iconColor)|\(s.iconSeason)"
    }

    /// The style an app or folder is drawn in: its own where it has one, the setting for all apps otherwise.
    /// Only apps follow the setting for all apps. A folder or file keeps its own icon until it is given a style.
    func style(named name: String, app: Bool = true) -> (style: String, color: String, text: String) {
        let own = store.config.icons[name]
        return (own?.style ?? (app ? settings.iconStyle : "original"), own?.color ?? settings.iconColor, own?.text ?? Self.initials(name))
    }

    /// "Google Chrome" becomes "GC", "Spotify" becomes "Sp".
    static func initials(_ name: String) -> String {
        let words = name.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).filter { !$0.isEmpty }
        if words.count >= 2 { return String(words[0].prefix(1) + words[1].prefix(1)).uppercased() }
        let word = words.first.map(String.init) ?? name
        return String(word.prefix(1)).uppercased() + String(word.dropFirst().prefix(1)).lowercased()
    }

    /// Applies a letter or tint style to a finished icon. `source` is the app's real icon, used for the automatic colour.
    private func styled(_ base: CGImage, source: CGImage?, name: String, app: Bool = true, design: String? = nil) -> CGImage {
        let st = drawnStyle(name, app: app, design: design)
        guard st.style != "original" else { return base }
        let color = st.color == "auto" ? PixelIcon.dominantColor(source ?? base) : RGB(hex: st.color)
        switch st.style {
        case "tint": return PixelIcon.tinted(base, color: color) ?? base
        case "letters", "badge":
            let text = String(PixelFont.gummy.clean(st.text).prefix(2))
            return PixelIcon.letters(text, color: color, glyphs: GummyData.glyphs, small: st.style == "badge" ? source : nil) ?? base
        default: return base
        }
    }

    /// The colour an icon takes from the shelf's design, or nil when icons do not match the shelf or this one is set to stay original.
    private func seasonColor(_ name: String, design: String?) -> RGB? {
        guard settings.iconSeason != "off", store.config.icons[name]?.style != "original" else { return nil }
        let id = design ?? activeStyle
        let p = Palette.named(id)
        return SeasonColors.color(design: id, mode: settings.iconSeason, seat: seats[name] ?? 0, plain: [p.fill2, p.fill])
    }

    /// The style an icon is drawn in once the shelf's design has had its say. The saved style is left alone, so it is back when matching is off.
    private func drawnStyle(_ name: String, app: Bool, design: String?) -> (style: String, color: String, text: String) {
        var st = style(named: name, app: app)
        if let color = seasonColor(name, design: design) {
            if st.style == "original" { st.style = "tint" }
            st.color = (st.style == "tint" ? Self.readable(color) : color).hex
        }
        return st
    }

    private static func readable(_ color: RGB) -> RGB {
        color.luma > Tokens.SeasonIcons.pale ? color.mix(RGB(0, 0, 0), Tokens.SeasonIcons.deepen) : color
    }

    private func styleKey(_ name: String, app: Bool = true, design: String? = nil) -> String {
        let st = drawnStyle(name, app: app, design: design)
        return "\(st.style)|\(st.color)|\(st.text)"
    }

    /// `design` draws it for another design than the one in use, for the gallery in Settings.
    func icon(for tile: Tile, colors: ShelfColors, design: String? = nil) -> CGImage? {
        switch tile.kind {
        case .divider: return nil
        case .trash:
            return cached("\(look)|trash|\(trashFull)") {
                let name = self.trashFull ? NSImage.trashFullName : NSImage.trashEmptyName
                return NSImage(named: name).flatMap { self.finish($0, grid: self.settings.pixelGrid) }
            }
        case .group:
            if let url = customIconURL(named: tile.name) {
                return cached("\(look)|custom|\(styleKey(tile.name, design: design))|\(url.path)") { PixelIcon.load(url).map { self.matched($0, name: tile.name, design: design) } }
            }
            let key = "\(look)|group|\(styleKey(tile.name, design: design))|\(design ?? activeStyle)|\(seats[tile.name] ?? 0)|\(colors.panel.r)|\(tile.members.joined(separator: "|"))"
            return cached(key) {
                let smooth = !self.settings.pixelated
                let grid = smooth ? Tokens.Icon.smoothSize : self.settings.pixelGrid
                let look = self.store.config.icons[tile.name]
                let own = look?.style
                // How many of its apps the folder shows side by side: nine small ones, one large one, or four.
                let across = own == "nine" ? 3 : (own == "first" ? 1 : 2)
                let small = max(8, self.settings.pixelGrid / across - (across == 1 ? 6 : 3))
                let members = tile.members.prefix(across * across).compactMap { self.fileIcon($0, grid: small, design: design) }
                // A folder with a letter style of its own shows its letters. Otherwise it shows what is inside.
                if own == "letters" || own == "badge" || own == "tint" {
                    let plate = PixelIcon.groupIcon(members: members, grid: grid, plate: colors.panel, rim: colors.panelRim, smooth: smooth)
                    return plate.map { self.tint(self.styled($0, source: own == "badge" ? $0 : nil, name: tile.name, design: design)) }
                }
                // With a colour of its own the plate takes that colour.
                var plate = colors.panel, rim = colors.panelRim
                if let hex = look?.color, hex != "auto", self.settings.iconSeason == "off" { plate = RGB(hex: hex); rim = plate.mix(RGB(0, 0, 0), 0.35) }
                return PixelIcon.groupIcon(members: members, grid: grid, plate: plate, rim: rim, smooth: smooth, across: across)
                    .map { self.tint($0) }
            }
        case .app, .folder:
            guard let path = tile.path else { return nil }
            return fileIcon(path, grid: settings.pixelGrid, design: design)
        }
    }

    /// The icon for any file, in the current look, or its replacement image if one was set.
    func fileIcon(_ path: String, grid: Int, design: String? = nil) -> CGImage? {
        let name = Self.displayName(path)
        let isApp = path.hasSuffix(".app")
        return cached("\(look)|\(grid)|\(styleKey(name, app: isApp, design: design))|\(path)") {
            if let url = self.replacementURL(for: path), let image = PixelIcon.load(url) { return self.matched(image, name: name, design: design) }
            // The unstyled icon is kept too, so drawing it in another colour does not start from the file again.
            let base = self.cached("base|\(self.settings.pixelated)|\(grid)|\(path)") {
                let source = NSWorkspace.shared.icon(forFile: path)
                return self.settings.pixelated ? PixelIcon.pixelate(source, grid: grid) : PixelIcon.smooth(source)
            }
            guard let base else { return nil }
            return self.tint(self.styled(base, source: base, name: name, app: isApp, design: design))
        }
    }

    private func finish(_ image: NSImage, grid: Int) -> CGImage? {
        (settings.pixelated ? PixelIcon.pixelate(image, grid: grid) : PixelIcon.smooth(image)).map { tint($0) }
    }

    /// A picture of the user's own takes the shelf's colour when icons match it, and is otherwise left as it is.
    private func matched(_ image: CGImage, name: String, design: String?) -> CGImage {
        tint(seasonColor(name, design: design).flatMap { PixelIcon.tinted(image, color: Self.readable($0)) } ?? image)
    }

    /// Black and white, when that is on. Matching the shelf wins over it.
    private func tint(_ image: CGImage) -> CGImage {
        settings.monochrome && settings.iconSeason == "off" ? (PixelIcon.gray(image) ?? image) : image
    }

    /// The picture to draw for an icon `side` points wide. At a size where every icon pixel covers a whole number of
    /// screen pixels it is drawn hard edged. In between, while it grows, a large hard-edged copy is scaled down
    /// smoothly, which keeps the blocks but stops them crawling.
    func drawable(_ image: CGImage, side: CGFloat, maxSide: CGFloat, scale: CGFloat) -> (image: CGImage, smooth: Bool) {
        guard settings.pixelated else { return (image, true) }
        let pixels = side * scale
        let width = CGFloat(image.width)
        if pixels >= width, (pixels / width).rounded() == pixels / width {
            return (enlarged(image, side: Int(pixels)), false)
        }
        let big = Int((max(maxSide, side) * scale / width).rounded(.up) * width)
        return (enlarged(image, side: max(big, image.width)), true)
    }

    /// The same picture enlarged to exactly `side` screen pixels with hard edges, so drawing it needs no scaling at all.
    func enlarged(_ image: CGImage, side: Int) -> CGImage {
        guard side > image.width, side <= 512 else { return image }
        cacheLock.lock(); defer { cacheLock.unlock() }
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

    /// A replacement is a PNG in the icons folder named after the app or folder, for example "Spotify.png".
    func replacementURL(for path: String) -> URL? { customIconURL(named: Self.displayName(path)) }

    func customIconURL(named name: String) -> URL? {
        let url = store.iconsDir.appendingPathComponent(name + ".png")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private func cached(_ key: String, _ make: () -> CGImage?) -> CGImage? {
        cacheLock.lock(); defer { cacheLock.unlock() }
        if let hit = iconCache[key] { return hit }
        let image = make()
        if let image { iconCache[key] = image }
        return image
    }

    /// Open apps that are not pinned get a tile too. Off only for demo pictures.
    var showsUnpinned = true { didSet { rebuild(config: store.config, apps: running.apps) } }

    // MARK: Design

    private var designCache: (minute: Int, key: String, day: (name: String, design: String))?

    /// Today's day and its design, looked up once a minute.
    private var today: (name: String, design: String) {
        let s = settings
        let minute = Int(Date().timeIntervalSinceReferenceDate / 60)
        let key = s.birthday + "|" + s.anniversary + "|" + s.holidaysOff.joined(separator: ",")
        if let hit = designCache, hit.minute == minute, hit.key == key { return hit.day }
        let day = Occasions.today(on: Date(), birthday: s.birthday, anniversary: s.anniversary, off: Set(s.holidaysOff))
        designCache = (minute, key, day)
        return day
    }

    /// The design in use right now: the chosen one, or the one for today's date.
    var activeStyle: String { settings.designMode == "auto" ? today.design : settings.shelfStyle }

    /// What the small mark on the shelf says, or nil when there is no mark.
    var dayName: String? { settings.designMode == "auto" && settings.showDayMark ? today.name : nil }

    /// The animated effect to draw, or empty for none.
    var activeEffect: String {
        settings.effects ? (Designs.named(activeStyle)?.effect ?? "") : ""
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

    /// Used out of total as one fraction, such as "18.2/32G".
    static func fraction(used: UInt64, total: UInt64) -> String {
        let gb = 1_073_741_824.0
        let whole = (Double(total) / gb).rounded()
        return String(format: "%.1f/%.0fG", min(Double(used) / gb, whole), whole)
    }

    /// The numbers at the right end of the shelf, left to right, each with its colour.
    var endNumbers: [(text: String, color: RGB)] {
        guard settings.showMemory else { return [] }
        var list: [(String, RGB)] = []
        if settings.memoryEnd != "own", let sys = systemMemory, sys.total > 0 {
            // The fraction takes its colour from how full the Mac is, not from its unit.
            let share = Double(sys.used) / Double(sys.total)
            let hex = share >= Tokens.Memory.full ? settings.memoryColorG : (share >= Tokens.Memory.busy ? settings.memoryColorM : settings.memoryColorK)
            list.append((Self.fraction(used: sys.used, total: sys.total), RGB(hex: hex)))
        }
        if settings.memoryEnd != "mac", ownMemory > 0 {
            let text = Self.short(ownMemory)
            list.append((text, memoryColor(text)))
        }
        return list
    }

    /// The colour a memory number is drawn in: one for K, one for M, one for G.
    func memoryColor(_ text: String) -> RGB {
        RGB(hex: text.hasSuffix("G") ? settings.memoryColorG : (text.hasSuffix("K") ? settings.memoryColorK : settings.memoryColorM))
    }

    /// "300K", "850M" or "1.2G".
    static func short(_ bytes: UInt64) -> String {
        let mb = Double(bytes) / 1_048_576
        if mb < 1 { return "\(max(1, Int((Double(bytes) / 1024).rounded())))K" }
        if mb < 1000 { return "\(Int(mb.rounded()))M" }
        return String(format: "%.1fG", mb / 1024)
    }
}
