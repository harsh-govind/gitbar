import GitCore
import SwiftUI

struct DiffBody: View {
    let file: FileChange
    let diff: FileDiff
    let commit: Commit?
    @LocalState private var showsLarge = false

    private var isImage: Bool {
        ImageTypes.extensions.contains((file.path as NSString).pathExtension.lowercased())
    }

    var body: some View {
        if isImage {
            ImageDiff(file: file, commit: commit)
        } else if diff.isBinary {
            Empty(icon: "doc.zipper", title: "Binary file", text: "There is no text to compare.")
        } else if file.path.hasSuffix("/") {
            Empty(
                icon: "folder",
                title: "Nested repository",
                text: "This folder is its own git repository."
            )
        } else if diff.lines.isEmpty {
            Empty(icon: "doc", title: "No text changes", text: emptyReason)
        } else if diff.lines.count > Limits.diffLines, !showsLarge {
            largeDiff
        } else {
            DiffLines(diff: diff, isCommitted: commit != nil)
        }
    }

    private var emptyReason: String {
        if diff.options.ignoresWhitespace, file.kind == .modified {
            return "Only whitespace changed, and whitespace changes are hidden."
        }
        return file.kind == .renamed
            ? "The file was renamed." : "The file is empty, or only its permissions changed."
    }

    private var largeDiff: some View {
        VStack(spacing: 12) {
            Empty(icon: "doc.text", title: "Large diff", text: "\(diff.lines.count) lines.")
                .fixedSize(horizontal: false, vertical: true)
            Button("Show it") { showsLarge = true }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
