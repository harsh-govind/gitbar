import SwiftUI

struct PublishSheet: View {
    @EnvironmentObject var store: Store
    @LocalState private var name = ""
    @LocalState private var isPrivate = true
    var body: some View {
        SheetBody(title: "Publish to GitHub") {
            Field(label: "Name", text: $name, focus: true)
            Toggle("Keep this code private", isOn: $isPrivate)
        } actions: {
            Button("Publish") {
                let n = name.trimmingCharacters(in: .whitespaces)
                let p = isPrivate
                store.perform("Publishing") {
                    try await $0.publish(name: n, isPrivate: p)
                    store.say("Published \(n)")
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
        }.onAppear { name = (store.repo?.name ?? "").replacingOccurrences(of: " ", with: "-") }
    }
}
