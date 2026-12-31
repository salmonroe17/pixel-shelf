import AppKit
import ApplicationServices
import ServiceManagement

/// The two system permissions the optional features need. Nothing here is asked for until a feature is switched on.
enum Permissions {
    static var accessibility: Bool { AXIsProcessTrusted() }

    static func requestAccessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    static var screenRecording: Bool { CGPreflightScreenCaptureAccess() }

    static func requestScreenRecording() { _ = CGRequestScreenCaptureAccess() }
}

/// Starting Pixel Shelf itself when you log in.
enum LoginItem {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    /// Returns an error message if the change did not work.
    static func set(_ on: Bool) -> String? {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}
