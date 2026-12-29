import GitCore
import SwiftUI

struct LineView: View, Equatable {
    let line: DiffLine
    let spans: [CodeSpan]
    let side: DiffSide
    let isPickable: Bool
    let isPicked: Bool
    let toggle: () -> Void

    static func == (left: LineView, right: LineView) -> Bool {
        left.line == right.line && left.spans == right.spans && left.side == right.side
            && left.isPickable == right.isPickable && left.isPicked == right.isPicked
    }

    private var sign: String {
        switch line.kind {
        case .add: "+"
        case .del: "−"
        default: " "
        }
    }

    private var tint: Color {
        switch line.kind {
        case .add: .green
        case .del: .red
        default: .clear
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            LineGutter(
                line: line,
                side: side,
                isPickable: isPickable,
                isPicked: isPicked,
                toggle: toggle
            )
            Text(sign)
                .foregroundStyle(tint)
                .frame(width: 18)
            Text(line.styled(with: spans, tint: tint))
                .foregroundStyle(line.kind == .note ? .secondary : .primary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.trailing, 10)
        }
        .font(.system(size: 12, design: .monospaced))
        .padding(.vertical, 1)
        .frame(maxHeight: side == .both ? nil : .infinity, alignment: .top)
        .background(tint.opacity(0.11))
    }
}
