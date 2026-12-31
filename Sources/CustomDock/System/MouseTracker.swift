import AppKit

/// Reports every pointer move, whichever app is in front. Mouse moves need no special permission.
final class MouseTracker {
    private var monitors: [Any] = []

    init(onMove: @escaping (NSPoint) -> Void) {
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { _ in onMove(NSEvent.mouseLocation) }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { event in
            onMove(NSEvent.mouseLocation)
            return event
        }) {
            monitors.append(local)
        }
    }

    deinit { monitors.forEach(NSEvent.removeMonitor) }
}
