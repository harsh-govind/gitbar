import GitCore
import SwiftUI

struct BranchSection: View {
    let title: String
    let branches: [Branch]

    var body: some View {
        if !branches.isEmpty {
            SectionTitle(title)
            ForEach(branches) { BranchRow(branch: $0) }
        }
    }
}
