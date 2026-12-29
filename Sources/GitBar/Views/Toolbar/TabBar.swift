import SwiftUI

struct TabBar: View {
    @EnvironmentObject var store: Store
    var body: some View {
        HStack(spacing: 0) {
            tab("Changes", .changes, count: store.status.files.count)
            tab("History", .history, count: 0)
        }
        .frame(height: 34).overlay(alignment: .bottom) { Divider() }
    }
    private func tab(_ t: String, _ v: Tab, count: Int) -> some View {
        let on = store.tab == v
        return Button {
            store.tab = v
        } label: {
            HStack(spacing: 6) {
                Text(t).fontWeight(on ? .semibold : .regular)
                if count > 0 {
                    Text("\(count)")
                        .font(.caption.monospacedDigit())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(.primary.opacity(0.1), in: Capsule())
                }
            }
            .foregroundStyle(on ? .primary : .secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                if on { Rectangle().fill(Color.accentColor).frame(height: 2) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
