import GitCore
import SwiftUI

struct ChecksIcon: View {
    let checks: Checks
    var body: some View {
        let (icon, color): (String, Color) =
            switch checks.state {
            case .passed: ("checkmark.circle.fill", .green)
            case .failed: ("xmark.circle.fill", .red)
            default: ("clock", .orange)
            }
        if checks.state != .none {
            Image(systemName: icon)
                .foregroundStyle(color)
                .help(checks.summary)
                .accessibilityLabel("Checks: \(checks.summary)")
        }
    }
}
