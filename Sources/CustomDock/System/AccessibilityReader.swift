import AppKit
import ApplicationServices

/// Reads other apps through the Accessibility API. Every call returns nothing until the user has allowed it.
enum AccessibilityReader {
    private static func value(_ element: AXUIElement, _ attribute: String) -> AnyObject? {
        var result: AnyObject?
        return AXUIElementCopyAttributeValue(element, attribute as CFString, &result) == .success ? result : nil
    }

    private static func children(_ element: AXUIElement) -> [AXUIElement] {
        (value(element, kAXChildrenAttribute) as? [AXUIElement]) ?? []
    }

    /// The badge text Apple's Dock shows for each app, keyed by the app's path.
    static func badges() -> [String: String] {
        guard Permissions.accessibility,
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return [:] }
        var result: [String: String] = [:]
        for list in children(AXUIElementCreateApplication(dock.processIdentifier)) {
            for item in children(list) {
                guard let label = value(item, "AXStatusLabel") as? String, !label.isEmpty,
                      let url = value(item, kAXURLAttribute) as? URL else { continue }
                result[url.standardizedFileURL.path] = label
            }
        }
        return result
    }

    struct Window {
        var title: String
        var frame: CGRect
        var element: AXUIElement
    }

    static func windows(of pid: pid_t) -> [Window] {
        guard Permissions.accessibility else { return [] }
        let app = AXUIElementCreateApplication(pid)
        let list = (value(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
        return list.compactMap { element in
            let title = (value(element, kAXTitleAttribute) as? String) ?? ""
            var origin = CGPoint.zero, size = CGSize.zero
            if let p = value(element, kAXPositionAttribute) { AXValueGetValue(p as! AXValue, .cgPoint, &origin) }
            if let s = value(element, kAXSizeAttribute) { AXValueGetValue(s as! AXValue, .cgSize, &size) }
            guard size.width > 40, size.height > 40 else { return nil }
            return Window(title: title.isEmpty ? "Untitled" : title, frame: CGRect(origin: origin, size: size), element: element)
        }
    }

    /// Brings one window to the front, taking it out of the Dock first if it was minimised.
    static func raise(_ window: Window, pid: pid_t) {
        AXUIElementSetAttributeValue(window.element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
        AXUIElementPerformAction(window.element, kAXRaiseAction as CFString)
        NSRunningApplication(processIdentifier: pid)?.activate()
    }

    /// Raises the window whose title and place match, for a click on a preview.
    static func raiseWindow(pid: pid_t, title: String, frame: CGRect) {
        let all = windows(of: pid)
        let match = all.first { $0.title == title && abs($0.frame.minX - frame.minX) < 4 && abs($0.frame.minY - frame.minY) < 4 }
            ?? all.first { $0.title == title }
        if let match { raise(match, pid: pid) } else { NSRunningApplication(processIdentifier: pid)?.activate() }
    }
}
