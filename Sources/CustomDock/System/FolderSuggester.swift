import Foundation

/// Sorts the apps on the dock into suggested folders, each with a name, two letters and a colour.
/// It reads the category every Mac app declares about itself, with a short list of well-known names as a fallback.
enum FolderSuggester {
    struct Kind {
        var name: String, letters: String, color: String
        /// Parts of the app's declared category, such as "developer-tools".
        var categories: [String]
        /// Parts of app names, for apps that declare no category.
        var names: [String]
    }

    static let kinds: [Kind] = [
        Kind(name: "Code", letters: "CO", color: "#1e7be0", categories: ["developer-tools"],
             names: ["xcode", "code", "terminal", "iterm", "unity", "godot", "docker", "github", "cursor", "warp", "claude"]),
        Kind(name: "Design", letters: "DE", color: "#ff5fa8", categories: ["graphics-design", "photography"],
             names: ["figma", "blender", "sketch", "photoshop", "illustrator", "affinity", "pixelmator", "aseprite", "canva"]),
        Kind(name: "Chat", letters: "CH", color: "#6fd62a", categories: ["social-networking"],
             names: ["slack", "messages", "whatsapp", "discord", "telegram", "signal", "zoom", "teams", "facetime", "mail"]),
        Kind(name: "Media", letters: "ME", color: "#6f4bd8", categories: ["music", "video", "entertainment"],
             names: ["spotify", "music", "tv", "vlc", "podcasts", "photos", "quicktime", "garageband", "audacity", "obs"]),
        Kind(name: "Web", letters: "WE", color: "#4fc3ff", categories: [],
             names: ["safari", "chrome", "firefox", "arc", "edge", "brave", "opera"]),
        Kind(name: "Work", letters: "WO", color: "#ff8a5c", categories: ["productivity", "business", "finance", "education", "reference"],
             names: ["notes", "pages", "numbers", "keynote", "word", "excel", "powerpoint", "notion", "calendar", "reminders", "drive", "textedit"]),
        Kind(name: "Games", letters: "GA", color: "#e8362a", categories: ["games"], names: ["steam", "epic games"]),
        Kind(name: "Tools", letters: "TO", color: "#5a6a80", categories: ["utilities"],
             names: ["activity monitor", "system settings", "calculator", "preview", "disk utility", "console", "app store"]),
    ]

    /// The category an app declares in its own Info.plist, lower case, or empty.
    static func declaredCategory(ofAppAt path: String) -> String {
        let url = URL(fileURLWithPath: path).appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return "" }
        return (plist["LSApplicationCategoryType"] as? String ?? "").lowercased()
    }

    /// The kind an app belongs to, or nil when nothing fits. Names win over categories, because many
    /// apps file themselves under a vague category such as productivity.
    static func kind(name: String, category: String) -> Kind? {
        let lowered = name.lowercased()
        let words = lowered.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        if let byName = kinds.first(where: { k in k.names.contains { $0.contains(" ") ? lowered == $0 : words.contains($0) } }) { return byName }
        guard !category.isEmpty else { return nil }
        return kinds.first { k in k.categories.contains { category.contains($0) } }
    }

    /// A folder is only worth making for two or more apps.
    static func plan(apps: [(path: String, name: String, category: String)]) -> [(kind: Kind, paths: [String])] {
        var byKind: [String: [String]] = [:]
        for app in apps {
            if let k = kind(name: app.name, category: app.category) { byKind[k.name, default: []].append(app.path) }
        }
        return kinds.compactMap { k in
            guard let paths = byKind[k.name], paths.count >= 2 else { return nil }
            return (k, paths)
        }
    }
}

extension ConfigStore {
    /// Sorts the apps that sit directly on the dock into suggested folders. Apps already in a folder stay there,
    /// and Finder stays on the dock. Returns how many folders were made.
    @discardableResult
    func arrangeIntoFolders(category: (String) -> String = FolderSuggester.declaredCategory) -> Int {
        let loose = config.items.filter { $0.kind == .app }.compactMap(\.path).filter { !$0.hasSuffix("/Finder.app") }
        let apps = loose.map { path in
            (path: path, name: URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent, category: category(path))
        }
        let plan = FolderSuggester.plan(apps: apps)
        guard !plan.isEmpty else { return 0 }
        update { c in
            for (kind, paths) in plan {
                // A folder of that name from an earlier run takes the apps instead of a second one being made.
                var name = kind.name
                if let i = c.items.firstIndex(where: { $0.kind == .group && $0.name == name }) {
                    c.items[i].apps = (c.items[i].apps ?? []) + paths
                    c.items.removeAll { $0.kind == .app && paths.contains($0.path ?? "") }
                    continue
                }
                if c.icons[name] != nil, c.items.contains(where: { $0.kind == .app && $0.path.map { URL(fileURLWithPath: $0).deletingPathExtension().lastPathComponent } == name }) {
                    name += " apps"
                }
                // The folder takes the place of its first app, so the dock keeps its rough order.
                guard let first = c.items.firstIndex(where: { $0.kind == .app && paths.contains($0.path ?? "") }) else { continue }
                c.items[first] = DockItem(kind: .group, name: name, apps: paths)
                c.items.removeAll { $0.kind == .app && paths.contains($0.path ?? "") }
                c.icons[name] = IconStyle(style: "letters", color: kind.color, text: kind.letters)
            }
        }
        return plan.count
    }
}
