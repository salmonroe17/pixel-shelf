import Darwin
import Foundation

/// Reads memory use with libproc, the same public calls Activity Monitor style tools use.
enum MemoryReader {
    /// The physical memory footprint of one process, in bytes. Zero if it cannot be read.
    static func footprint(_ pid: pid_t) -> UInt64 {
        var info = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
        }
        return result == 0 ? info.ri_phys_footprint : 0
    }

    static func ownFootprint() -> UInt64 { footprint(getpid()) }

    /// Memory in use on the whole Mac and how much it has, in bytes. Used is app memory, wired and compressed,
    /// the same sum Activity Monitor calls Memory Used. Nil if it cannot be read.
    static func system() -> (used: UInt64, total: UInt64)? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count) }
        }
        guard result == KERN_SUCCESS else { return nil }
        var page: vm_size_t = 0
        host_page_size(mach_host_self(), &page)
        let app = UInt64(stats.internal_page_count) - min(UInt64(stats.internal_page_count), UInt64(stats.purgeable_count))
        let pages = app + UInt64(stats.wire_count) + UInt64(stats.compressor_page_count)
        let total = ProcessInfo.processInfo.physicalMemory
        return (min(pages * UInt64(page), total), total)
    }

    /// Every process id mapped to its parent.
    static func parents() -> [pid_t: pid_t] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [:] }
        var pids = [pid_t](repeating: 0, count: Int(count) + 64)
        let filled = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        var map: [pid_t: pid_t] = [:]
        for pid in pids.prefix(Int(max(0, filled))) where pid > 0 {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            if proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size {
                map[pid] = pid_t(info.pbi_ppid)
            }
        }
        return map
    }

    /// The footprint of each app plus every process it started, directly or not.
    static func totals(for apps: [pid_t]) -> [pid_t: UInt64] {
        var children: [pid_t: [pid_t]] = [:]
        for (pid, parent) in parents() { children[parent, default: []].append(pid) }
        var result: [pid_t: UInt64] = [:]
        let roots = Set(apps)
        for app in apps {
            var total: UInt64 = 0
            var stack = [app]
            var seen = Set<pid_t>()
            while let pid = stack.popLast() {
                guard seen.insert(pid).inserted else { continue }
                total += footprint(pid)
                // Another app started from this one is counted under its own icon.
                stack += (children[pid] ?? []).filter { !roots.contains($0) }
            }
            result[app] = total
        }
        return result
    }
}

/// Refreshes the per-app numbers on a timer while the setting is on.
final class MemoryMonitor {
    private var timer: Timer?
    private let queue = DispatchQueue(label: "customdock.memory", qos: .utility)
    private let pids: () -> [pid_t]
    private let publish: ([pid_t: UInt64]) -> Void

    init(pids: @escaping () -> [pid_t], publish: @escaping ([pid_t: UInt64]) -> Void) {
        self.pids = pids
        self.publish = publish
    }

    func setEnabled(_ on: Bool) {
        if on, timer == nil {
            let t = Timer(timeInterval: Tokens.Memory.refresh, repeats: true) { [weak self] _ in self?.sample() }
            RunLoop.main.add(t, forMode: .common)
            timer = t
            sample()
        } else if !on, timer != nil {
            timer?.invalidate()
            timer = nil
            publish([:])
        }
    }

    private func sample() {
        let list = pids()
        queue.async { [publish] in
            let totals = MemoryReader.totals(for: list)
            DispatchQueue.main.async { publish(totals) }
        }
    }
}
