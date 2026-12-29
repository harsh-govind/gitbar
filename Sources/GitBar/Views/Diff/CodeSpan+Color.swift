import GitCore
import SwiftUI

extension CodeSpan.Kind {
    var color: Color {
        switch self {
        case .keyword: .pink
        case .string: .orange
        case .comment: .secondary
        case .number: .purple
        case .type: .teal
        }
    }
}
