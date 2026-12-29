import GitCore
import SwiftUI

struct CoAuthorSheet: View {
    @EnvironmentObject var store: Store
    @LocalState private var name = ""
    @LocalState private var email = ""

    private var author: CoAuthor? { CoAuthor(name: name, email: email) }

    var body: some View {
        SheetBody(
            title: "Add co-author",
            message: "Use the email on their GitHub account so the commit shows on their profile."
        ) {
            Field(label: "Name", text: $name, focus: true)
            Field(label: "Email", text: $email, prompt: "name@example.com")
        } actions: {
            Button("Add") {
                if let author { store.addCoAuthor(author) }
                store.sheet = nil
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(author == nil)
        }
    }
}
