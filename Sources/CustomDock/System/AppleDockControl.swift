import Foundation

/// The only code that changes Apple's Dock settings. It always saves a backup first,
/// and scripts/restore-apple-dock.sh puts the backup back.
enum AppleDockControl {
    private static let flag = "appleDockHiddenByCustomDock"
    /// Every key this file writes. Keep in step with scripts/restore-apple-dock.sh.
    private static let writtenKeys = ["autohide", "autohide-delay"]

    static var hiddenByUs: Bool { UserDefaults.standard.bool(forKey: flag) }

    @discardableResult
    private static func run(_ tool: String, _ args: [String]) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return (-1, error.localizedDescription) }
        process.waitUntilExit()
        let text = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (process.terminationStatus, text.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    static func latestBackup(in dir: URL) -> URL? {
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.lastPathComponent.hasPrefix("apple-dock-") && $0.pathExtension == "plist" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }.last
    }

    /// Saves every Apple Dock setting to a dated file. Returns nil if that failed.
    static func backup(to dir: URL) -> URL? {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let stamp = DateFormatter()
        stamp.dateFormat = "yyyyMMdd-HHmmss"
        let file = dir.appendingPathComponent("apple-dock-\(stamp.string(from: Date())).plist")
        let result = run("/usr/bin/defaults", ["export", "com.apple.dock", file.path])
        return result.status == 0 && FileManager.default.fileExists(atPath: file.path) ? file : nil
    }

    /// Sets Apple's Dock to hide itself and wait so long before showing that it never appears. Returns an error message on failure.
    static func hide(backupsDir: URL) -> String? {
        guard backup(to: backupsDir) != nil else { return "The backup could not be saved, so nothing was changed." }
        let a = run("/usr/bin/defaults", ["write", "com.apple.dock", "autohide", "-bool", "true"])
        let b = run("/usr/bin/defaults", ["write", "com.apple.dock", "autohide-delay", "-float", String(Tokens.AppleDock.hideDelaySeconds)])
        guard a.status == 0, b.status == 0 else { return a.output + b.output }
        run("/usr/bin/killall", ["Dock"])
        UserDefaults.standard.set(true, forKey: flag)
        return nil
    }

    /// Puts the newest backup back and restarts Apple's Dock.
    static func restore(backupsDir: URL) -> String? {
        guard let file = latestBackup(in: backupsDir) else { return "No backup was found in \(backupsDir.path)." }
        let result = run("/usr/bin/defaults", ["import", "com.apple.dock", file.path])
        guard result.status == 0 else { return result.output }
        // Importing only adds and replaces, so remove what Pixel Shelf wrote if the backup did not have it.
        let saved = NSDictionary(contentsOf: file)
        for key in writtenKeys where saved?[key] == nil {
            run("/usr/bin/defaults", ["delete", "com.apple.dock", key])
        }
        run("/usr/bin/killall", ["Dock"])
        UserDefaults.standard.set(false, forKey: flag)
        return nil
    }
}
