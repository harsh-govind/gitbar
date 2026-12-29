import SwiftUI

struct SummaryField: View {
    @EnvironmentObject var store: Store

    var body: some View {
        TextField("Summary", text: $store.summary)
            .textFieldStyle(.plain)
            .padding(.horizontal, 8)
            .frame(height: 28)
            .modifier(FieldBox())
            .overlay(alignment: .trailing) { counter }
    }

    @ViewBuilder private var counter: some View {
        if store.summary.count > Limits.summaryLength {
            Text("\(store.summary.count)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.orange)
                .padding(.trailing, 6)
                .help("Summaries over \(Limits.summaryLength) characters are often cut off")
        }
    }
}
