import SwiftUI

struct FileCount: View {
    let count: Int

    var body: some View {
        Text("\(count) \(count == 1 ? "file" : "files")")
    }
}
