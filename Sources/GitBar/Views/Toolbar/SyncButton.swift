import SwiftUI

struct SyncButton: View {
    @EnvironmentObject var store: Store
    @LocalState private var hover = false

    private var info: (String, String) {
        let r = store.remote ?? ""
        switch store.sync {
        case .publishRepo: return ("square.and.arrow.up", "Publish repository")
        case .publishBranch: return ("arrow.up.to.line", "Publish branch")
        case .pull: return ("arrow.down", "Pull \(r)")
        case .push: return ("arrow.up", "Push \(r)")
        case .fetch: return ("arrow.triangle.2.circlepath", "Fetch \(r)")
        }
    }
    private var caption: String {
        if store.busy != nil { return store.progress.isEmpty ? "Working…" : store.progress }
        if store.fetching { return "Checking for updates…" }
        switch store.sync {
        case .publishRepo: return "Put this on GitHub"
        case .publishBranch: return "Only on this Mac"
        default:
            guard let d = store.lastFetch else { return "Never fetched" }
            return "Fetched "
                + (Date().timeIntervalSince(d) < 60
                    ? "just now" : d.formatted(.relative(presentation: .named)))
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Button {
                store.runSync()
            } label: {
                HStack(spacing: 10) {
                    if store.busy != nil {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 16)
                    } else {
                        Image(systemName: info.0)
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.busy ?? info.1)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                        Text(caption)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    AheadBehind(ahead: store.status.ahead, behind: store.status.behind)
                }
                .padding(.leading, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).disabled(store.busy != nil || store.operation != nil)
            Menu {
                Button("Fetch") { store.fetch() }
                Button("Pull") { store.pull() }
                Button("Pull with rebase") { store.pull(rebase: true) }
                Button("Push") { store.push() }
                Divider()
                Button("Force push…", role: .destructive) { store.push(force: true) }
            } label: {
                Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
            }
            .menuStyle(.button)
            .buttonStyle(IconButton())
            .menuIndicator(.hidden)
            .fixedSize()
            .disabled(store.remote == nil || store.busy != nil || store.operation != nil)
            .padding(.horizontal, 6)
            .accessibilityLabel("More sync actions")
        }
        .background(Color.primary.opacity(hover ? 0.05 : 0)).onHover { hover = $0 }
    }
}
