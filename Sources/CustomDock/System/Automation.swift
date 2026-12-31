import AppKit

/// The few things that have no direct public call and go through AppleScript instead.
/// macOS asks the user to allow each target app the first time.
enum Automation {
    @discardableResult
    static func run(_ source: String) -> (ok: Bool, text: String) {
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error {
            return (false, (error[NSAppleScript.errorMessage] as? String) ?? "The request was not allowed.")
        }
        return (true, result?.stringValue ?? "")
    }

    /// Explains why a permission is about to be asked for. Shown once per key. Returns false if the user backs out.
    static func explainOnce(key: String, title: String, text: String) -> Bool {
        let flag = "explained." + key
        if UserDefaults.standard.bool(forKey: flag) { return true }
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.addButton(withTitle: "Continue")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return false }
        UserDefaults.standard.set(true, forKey: flag)
        return true
    }

    static func hasExplained(_ key: String) -> Bool { UserDefaults.standard.bool(forKey: "explained." + key) }

    static func report(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.runModal()
    }

    private static func quoted(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    // MARK: Login items of other apps

    static let loginKey = "loginItems"
    private static let loginWhy = "To turn Open at Login on or off for another app, Custom Dock asks System Events to change your login items. macOS will ask you to allow this once."

    /// Only asks System Events once the user has used the menu item before, so no prompt appears unasked.
    static func isLoginItem(_ path: String) -> Bool {
        hasExplained(loginKey) && loginPaths().contains(path)
    }

    private static func loginPaths() -> [String] {
        var error: NSDictionary?
        guard let list = NSAppleScript(source: "tell application \"System Events\" to get the path of every login item")?
            .executeAndReturnError(&error), error == nil else { return [] }
        guard list.numberOfItems > 0 else { return [] }
        return (1...list.numberOfItems).compactMap { list.atIndex($0)?.stringValue }
    }

    static func toggleLoginItem(path: String, name: String) {
        guard explainOnce(key: loginKey, title: "Open at Login", text: loginWhy) else { return }
        let result: (ok: Bool, text: String)
        if loginPaths().contains(path) {
            result = run("tell application \"System Events\" to delete (every login item whose path is \(quoted(path)))")
        } else {
            result = run("tell application \"System Events\" to make login item at end with properties {path:\(quoted(path)), hidden:false}")
        }
        if !result.ok { report("Open at Login could not be changed", result.text) }
    }
}
