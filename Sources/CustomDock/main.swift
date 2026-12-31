import AppKit

let arguments = CommandLine.arguments
let app = NSApplication.shared
if let i = arguments.firstIndex(of: "--snapshot"), i + 1 < arguments.count {
    MainActor.assumeIsolated { Snapshot.run(path: arguments[i + 1], arguments: arguments) }
    exit(0)
}
if arguments.contains("--selftest") { exit(SelfTest.run()) }
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
