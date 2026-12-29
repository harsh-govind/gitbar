import GitCore
import SwiftUI

struct LineGutter: View {
    let line: DiffLine
    let side: DiffSide
    let isPickable: Bool
    let isPicked: Bool
    let toggle: () -> Void

    var body: some View {
        if isPickable {
            Button(action: toggle) { numbers }
                .buttonStyle(.plain)
                .help(
                    isPicked
                        ? "Leave this line out of the commit" : "Include this line in the commit"
                )
                .accessibilityLabel("Line \(line.new ?? line.old ?? 0)")
                .accessibilityValue(isPicked ? "included" : "left out")
        } else {
            numbers
        }
    }

    private var numbers: some View {
        HStack(spacing: 0) {
            if side != .new { number(line.old) }
            if side != .old { number(line.new) }
        }
        .padding(.trailing, 6)
        .font(.system(size: 10.5, design: .monospaced))
        .foregroundStyle(isPicked ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
        .frame(maxHeight: .infinity, alignment: .center)
        .background(isPicked ? Color.accentColor.opacity(0.32) : .clear)
        .contentShape(Rectangle())
    }

    private func number(_ value: Int?) -> some View {
        Text(value.map(String.init) ?? "").frame(width: 38, alignment: .trailing)
    }
}
