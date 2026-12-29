import GitCore
import SwiftUI

struct CreateSheet: View {
    @EnvironmentObject var store: Store
    let path: String
    var body: some View {
        SheetBody(
            title: "Create a repository here?",
            message:
                "\((path as NSString).abbreviatingWithTildeInPath) isn't a git repository yet. Your files stay as they are."
        ) {
        } actions: {
            Button("Create repository") {
                store.perform("Creating repository") { _ in
                    if await Git.topLevel(of: path) == nil { try await Git.initialize(at: path) }
                    store.register([await Git.topLevel(of: path) ?? path])
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
    }
}
