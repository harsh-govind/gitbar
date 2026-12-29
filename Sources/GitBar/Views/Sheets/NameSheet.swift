import SwiftUI

struct NameSheet: View {
    let title: String, field: String, button: String
    var initial = "", note: String? = nil
    let action: (String) -> Void
    @LocalState private var name = ""
    private var clean: String {
        name.branchName
    }
    var body: some View {
        SheetBody(title: title, message: note) {
            Field(label: field, text: $name, focus: true)
        } actions: {
            Button(button) { action(clean) }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(clean.isEmpty || clean == initial)
        }.onAppear { name = initial }
    }
}
