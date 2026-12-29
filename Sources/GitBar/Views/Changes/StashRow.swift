import SwiftUI

struct StashRow: View {
    @EnvironmentObject var store: Store
    var body: some View {
        Menu {
            ForEach(store.stashes) { s in
                Menu("\(s.message) (\(s.date.formatted(.relative(presentation: .named))))") {
                    Button("Restore") { store.restore(s) }
                    Button("Discard…", role: .destructive) { store.askDrop(s) }
                }
            }
        } label: {
            HStack {
                Image(systemName: "tray.full")
                Text("Stashed changes")
                Spacer()
                Text("\(store.stashes.count)").foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .padding(.horizontal, 14)
        .frame(height: 32)
    }
}
