import AppKit

/// Guesses whether a display is showing a full-screen Space, using only the public window list.
/// A full-screen Space has no menu bar, and one window as wide as the display and nearly as tall.
enum FullScreenDetector {
    static func isFullScreen(_ screen: NSScreen) -> Bool {
        guard let primary = NSScreen.screens.first else { return false }
        let f = screen.frame
        let bounds = CGRect(x: f.minX, y: primary.frame.maxY - f.maxY, width: f.width, height: f.height)
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return false }
        let menuLevel = Int(CGWindowLevelForKey(.mainMenuWindow))
        let own = getpid()
        var hasMenuBar = false
        var hasCoveringWindow = false
        for window in list {
            guard let layer = window[kCGWindowLayer as String] as? Int,
                  let dict = window[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: dict), bounds.intersects(rect) else { continue }
            if layer == menuLevel, rect.width >= bounds.width - 1, rect.height < 80 { hasMenuBar = true }
            let pid = window[kCGWindowOwnerPID as String] as? pid_t
            if layer == 0, pid != own, rect.width >= bounds.width - 1, rect.height >= bounds.height - 80 {
                hasCoveringWindow = true
            }
        }
        return hasCoveringWindow && !hasMenuBar
    }
}
