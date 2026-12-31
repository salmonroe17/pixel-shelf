import AppKit
import SwiftUI

/// A borderless window that floats over every Space and never takes focus.
final class DockPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Receives the mouse for the dock and passes it to the controller. The SwiftUI drawing sits inside it.
final class DockHostView: NSView {
    weak var controller: DockPanelController?
    private let hosting: NSView

    init(content: some View) {
        hosting = NSHostingView(rootView: content)
        super.init(frame: .zero)
        hosting.autoresizingMask = [.width, .height]
        addSubview(hosting)
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { self }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func point(_ event: NSEvent) -> CGPoint { convert(event.locationInWindow, from: nil) }

    override func mouseDown(with event: NSEvent) { controller?.mouseDown(at: point(event)) }
    override func mouseDragged(with event: NSEvent) { controller?.mouseDragged(to: point(event)) }
    override func mouseUp(with event: NSEvent) { controller?.mouseUp(at: point(event)) }
    override func rightMouseDown(with event: NSEvent) { controller?.rightClick(at: point(event), event: event) }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { draggingUpdated(sender) }
    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        controller?.fileDragMoved(to: convert(sender.draggingLocation, from: nil), files: Self.files(sender)) ?? []
    }
    override func draggingExited(_ sender: NSDraggingInfo?) { controller?.fileDragEnded() }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        controller?.fileDrop(at: convert(sender.draggingLocation, from: nil), files: Self.files(sender)) ?? false
    }

    private static func files(_ info: NSDraggingInfo) -> [URL] {
        (info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
    }
}
