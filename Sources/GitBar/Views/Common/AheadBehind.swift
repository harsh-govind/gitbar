import SwiftUI

struct AheadBehind: View {
    let ahead: Int, behind: Int
    var body: some View {
        HStack(spacing: 5) {
            if ahead > 0 { Text("↑\(ahead)").accessibilityLabel("\(ahead) to push") }
            if behind > 0 { Text("↓\(behind)").accessibilityLabel("\(behind) to pull") }
        }
        .font(.caption.weight(.medium).monospacedDigit()).foregroundStyle(.secondary)
    }
}
