import GitCore
import SwiftUI

struct CloneSheet: View {
    @EnvironmentObject var store: Store
    @LocalState private var text = ""
    @LocalState private var folder: String = Preferences.value(.cloneFolder) ?? NSHomeDirectory()
    @LocalState private var hosted: [HostedRepo] = []
    @LocalState private var note: String?

    private var source: CloneSource { CloneSource(text) }
    private var destination: String { folder + "/" + source.name }
    private var matches: [HostedRepo] {
        hosted.filter { text.isEmpty || $0.nameWithOwner.localizedCaseInsensitiveContains(text) }
    }

    var body: some View {
        SheetBody(title: "Clone a repository") {
            Field(
                label: "URL or owner/name",
                text: $text,
                prompt: "https://github.com/owner/name",
                focus: true
            )
            if !matches.isEmpty {
                HostedRepoList(repos: matches, picked: $text)
            } else if let note {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text((destination as NSString).abbreviatingWithTildeInPath)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Choose folder…", action: chooseFolder)
            }
            .font(.callout)
        } actions: {
            Button("Clone", action: clone)
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(source.name.isEmpty)
        }
        .task { await loadHosted() }
    }

    private func loadHosted() async {
        do {
            hosted = try await Git.hostedRepos()
        } catch {
            note = "Sign in with “gh auth login” to list your GitHub repositories here."
        }
    }

    private func chooseFolder() {
        guard let picked = store.pick("Choose", message: "Where should the clone go?")?.first else {
            return
        }
        folder = picked.path
        Preferences.set(folder, for: .cloneFolder)
    }

    private func clone() {
        let source = source
        let destination = destination
        let store = store
        store.perform("Cloning \(source.name)") { _ in
            try await Git.clone(source.url, to: destination, onProgress: store.onProgress)
            store.register([destination])
        }
    }
}
