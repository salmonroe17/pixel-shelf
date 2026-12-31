import AppKit

enum TrashService {
    static var url: URL {
        (try? FileManager.default.url(for: .trashDirectory, in: .userDomainMask, appropriateFor: nil, create: false))
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(".Trash")
    }

    /// macOS only lets an app look inside the Trash with Full Disk Access. Without it this reports nil.
    static func isFull() -> Bool? {
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: url.path) else { return nil }
        return items.contains { $0 != ".DS_Store" }
    }

    static func open() {
        NSWorkspace.shared.open(url)
    }

    static func trash(_ files: [URL]) {
        NSWorkspace.shared.recycle(files) { _, error in
            if let error { Automation.report("Could not move to the Trash", error.localizedDescription) }
        }
    }

    /// Returns true if Finder emptied the Trash.
    @discardableResult
    static func empty() -> Bool {
        let why = "To empty the Trash, Pixel Shelf asks Finder to do it, the same as choosing Empty Trash in Finder. macOS will ask you to allow this once. Emptying the Trash cannot be undone."
        guard Automation.explainOnce(key: "emptyTrash", title: "Empty Trash", text: why) else { return false }
        let result = Automation.run("tell application \"Finder\" to empty trash")
        if !result.ok { Automation.report("The Trash could not be emptied", result.text) }
        return result.ok
    }
}
