import SwiftUI

struct CodeLines: View {
    let lines: [String]

    var body: some View {
        Text(lines.map { $0.isEmpty ? " " : $0 }.joined(separator: "\n"))
            .font(.system(size: 12, design: .monospaced))
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}
