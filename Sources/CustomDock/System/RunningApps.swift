import AppKit

struct RunningApp: Equatable {
    var pid: pid_t
    var path: String
    var name: String
    var bundleID: String?
    var launched: Date
}

/// Keeps a live list of the apps that would show in a Dock.
final class RunningApps: ObservableObject {
    @Published private(set) var apps: [RunningApp] = []
    @Published private(set) var frontPID: pid_t = 0
    private var observers: [NSObjectProtocol] = []

    init() {
        let center = NSWorkspace.shared.notificationCenter
        let names: [NSNotification.Name] = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
        ]
        for name in names {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.refresh()
            })
        }
        refresh()
    }

    func refresh() {
        let list = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
            .compactMap { app -> RunningApp? in
                guard let url = app.bundleURL else { return nil }
                return RunningApp(pid: app.processIdentifier,
                                  path: url.standardizedFileURL.path,
                                  name: app.localizedName ?? url.deletingPathExtension().lastPathComponent,
                                  bundleID: app.bundleIdentifier,
                                  launched: app.launchDate ?? .distantPast)
            }
            .sorted { $0.launched < $1.launched }
        if list != apps { apps = list }
        let front = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0
        if front != frontPID { frontPID = front }
    }

    func app(atPath path: String) -> RunningApp? { apps.first { $0.path == path } }
}
