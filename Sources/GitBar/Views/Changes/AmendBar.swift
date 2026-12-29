import SwiftUI

struct AmendBar: View {
    @EnvironmentObject var store: Store

    var body: some View {
        HStack {
            Text("Amending last commit").foregroundStyle(.secondary)
            Spacer()
            Button("Cancel") { store.stopAmend() }.buttonStyle(.link)
        }
        .font(.caption)
    }
}
