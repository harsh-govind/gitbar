import SwiftUI

struct SettingsSheet: View {
    @EnvironmentObject var store: Store
    @LocalState private var url = ""
    @LocalState private var user = ""
    @LocalState private var email = ""
    @LocalState private var original = ("", "", "")
    @LocalState private var ready = false
    var body: some View {
        let remote = store.remote ?? "origin"
        SheetBody(title: "Repository settings") {
            Field(
                label: "Remote (\(remote))",
                text: $url,
                prompt: "https://github.com/owner/name.git"
            )
            Field(label: "Author name", text: $user)
            Field(label: "Author email", text: $email)
            Text("The author applies to this repository only.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } actions: {
            Button("Save") {
                let new = (url.trimmingCharacters(in: .whitespaces), user, email)
                let old = original
                store.perform("Saving") { g in
                    if new.0 != old.0 { try await g.setRemote(remote, url: new.0) }
                    if new.1 != old.1 { try await g.setConfig("user.name", new.1) }
                    if new.2 != old.2 { try await g.setConfig("user.email", new.2) }
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(!ready)
        }
        .task {
            let g = store.git
            url = await g.remoteURL(remote) ?? ""
            user = await g.config("user.name") ?? ""
            email = await g.config("user.email") ?? ""
            original = (url, user, email)
            ready = true
        }
    }
}
