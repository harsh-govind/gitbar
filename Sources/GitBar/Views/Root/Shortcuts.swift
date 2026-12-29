import SwiftUI

struct Shortcuts: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ZStack {
            Button("") { store.foldout = .repos }.keyboardShortcut("t")
            Button("") { store.openOverview() }
                .keyboardShortcut("0")
                .disabled(store.repo == nil)
            Button("") { store.chooseFolder() }.keyboardShortcut("o")
            Button("") {
                store.refresh()
                store.loadBadges()
            }.keyboardShortcut("r")
            Button("") { store.sheet = .appSettings }.keyboardShortcut(",")
            if store.repo != nil, !store.overview {
                Button("") { store.tab = .changes }.keyboardShortcut("1")
                Button("") { store.tab = .history }.keyboardShortcut("2")
                Button("") { store.foldout = .branches }.keyboardShortcut("b")
                Button("") { store.sheet = .newBranch(from: nil, label: store.branchLabel) }
                    .keyboardShortcut("n", modifiers: [.command, .shift])
                Button("") { store.push() }.keyboardShortcut("p")
                Button("") { store.pull() }.keyboardShortcut("p", modifiers: [.command, .shift])
                Button("") { store.openInEditor() }.keyboardShortcut("e")
            }
        }
        .opacity(0)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .disabled(store.sheet != nil)
    }
}
