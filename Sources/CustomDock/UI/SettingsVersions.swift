import SwiftUI

/// The Versions tab: every version and what was new in it.
extension SettingsView {
    var versions: some View {
        Group {
            caption("You have Pixel Shelf \(Versions.current).")
            ForEach(Versions.all, id: \.number) { v in
                card {
                    block {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(v.number).font(.system(size: 15, weight: .semibold)).monospacedDigit()
                            Text(v.date).font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                        Text(v.notes.joined(separator: "  ·  ")).font(.system(size: 12)).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}
