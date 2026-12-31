import Foundation

/// Reads the pinned apps and folders from Apple's Dock. Read only: it never writes to com.apple.dock.
enum AppleDockReader {
    static func read() -> (apps: [String], folders: [String]) {
        guard let defaults = UserDefaults(suiteName: "com.apple.dock") else { return ([], []) }
        return (paths(defaults.array(forKey: "persistent-apps"), wantDirectories: false),
                paths(defaults.array(forKey: "persistent-others"), wantDirectories: true))
    }

    private static func paths(_ raw: [Any]?, wantDirectories: Bool) -> [String] {
        var result: [String] = []
        for case let entry as [String: Any] in raw ?? [] {
            guard let type = entry["tile-type"] as? String,
                  type == (wantDirectories ? "directory-tile" : "file-tile"),
                  let tile = entry["tile-data"] as? [String: Any],
                  let file = tile["file-data"] as? [String: Any],
                  let string = file["_CFURLString"] as? String else { continue }
            let url = URL(string: string) ?? URL(fileURLWithPath: string)
            var path = url.path
            if path.count > 1, path.hasSuffix("/") { path.removeLast() }
            if FileManager.default.fileExists(atPath: path), !result.contains(path) { result.append(path) }
        }
        return result
    }
}
