import AppKit

/// Launching and controlling other apps.
enum AppActions {
    static func open(path: String) {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: config)
    }

    static func open(files: [URL], withApp path: String) {
        NSWorkspace.shared.open(files, withApplicationAt: URL(fileURLWithPath: path),
                                configuration: NSWorkspace.OpenConfiguration())
    }

    static func running(_ pid: pid_t?) -> NSRunningApplication? {
        pid.flatMap { NSRunningApplication(processIdentifier: $0) }
    }

    static func reveal(_ path: String) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }
}
