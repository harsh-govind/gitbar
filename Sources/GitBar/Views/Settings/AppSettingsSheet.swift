import GitCore
import SwiftUI

struct AppSettingsSheet: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("GitBar settings").font(.title3.weight(.semibold))
            Form {
                LabeledContent("Open GitBar from anywhere") { ShortcutRecorder() }
                Picker("Menu bar", selection: $store.menuBarStatus) {
                    ForEach(MenuBarStatus.allCases) { Text($0.label).tag($0) }
                }
                Toggle(
                    "Open at login",
                    isOn: Binding(get: { store.opensAtLogin }, set: { _ in store.toggleLogin() })
                )
                Toggle("Notify me when my pull request checks finish", isOn: $store.notifiesChecks)
                Toggle("Check for updates daily", isOn: $store.checksUpdates)
                Picker(
                    "Editor",
                    selection: Binding(
                        get: { store.editor?.id ?? "" },
                        set: { store.editorID = $0 }
                    )
                ) {
                    ForEach(store.installedEditors) { Text($0.name).tag($0.id) }
                }
                Picker("Terminal", selection: $store.terminalID) {
                    ForEach(store.installedTerminals) { Text($0.name).tag($0.id) }
                }
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.version.map { "Version \($0)" } ?? "Development build")
                    if let v = store.update {
                        Button("Get version \(v)") { store.open(Updates.page) }.buttonStyle(.link)
                    } else if let n = store.updateNote {
                        Text(n)
                    } else {
                        Button("Check for updates") { store.checkForUpdate(now: true) }.buttonStyle(
                            .link
                        )
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                Spacer()
                Button("Done") { store.sheet = nil }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
