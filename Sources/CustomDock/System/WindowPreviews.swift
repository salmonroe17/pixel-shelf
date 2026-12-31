import AppKit
import ScreenCaptureKit

struct WindowShot {
    var title: String
    var frame: CGRect
    var image: CGImage
}

/// Takes small pictures of an app's windows. Needs Screen Recording permission.
enum WindowPreviews {
    static func capture(pid: pid_t) async -> [WindowShot] {
        guard Permissions.screenRecording,
              let content = try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: false) else { return [] }
        let windows = content.windows.filter {
            $0.owningApplication?.processID == pid && $0.windowLayer == 0
                && $0.frame.width > 120 && $0.frame.height > 80 && !($0.title ?? "").isEmpty
        }.prefix(6)
        var shots: [WindowShot] = []
        for window in windows {
            let config = SCStreamConfiguration()
            let scale = (Tokens.Preview.thumbHeight * 2) / window.frame.height
            config.width = max(2, Int(window.frame.width * scale))
            config.height = max(2, Int(window.frame.height * scale))
            config.showsCursor = false
            let filter = SCContentFilter(desktopIndependentWindow: window)
            if let image = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) {
                shots.append(WindowShot(title: window.title ?? "", frame: window.frame, image: image))
            }
        }
        return shots
    }
}
