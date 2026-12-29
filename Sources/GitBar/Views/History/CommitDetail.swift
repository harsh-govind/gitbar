import SwiftUI

struct CommitDetail: View {
    @EnvironmentObject var store: Store

    var body: some View {
        if let span = store.commitSpan {
            VStack(spacing: 0) {
                if store.selectedCommits.count == 1 {
                    CommitHeader(commit: span.newest)
                } else {
                    SelectionHeader(span: span)
                }
                Divider()
                HStack(spacing: 0) {
                    CommitFileList()
                    Divider()
                    if let file = store.diffFile, let diff = store.diff {
                        VStack(spacing: 0) {
                            DiffHeader(file: file, diff: diff)
                            DiffBody(file: file, diff: diff, span: span).id(span.id + file.path)
                        }
                    } else {
                        Color.clear
                    }
                }
            }
        } else if store.commitIDs.count > 1 {
            Empty(
                icon: "square.stack.3d.up",
                title: "\(store.commitIDs.count) commits selected",
                text: "Select commits that follow each other to see their changes together."
            )
        } else {
            Empty(icon: "clock", title: "No commit selected", text: "")
        }
    }
}
