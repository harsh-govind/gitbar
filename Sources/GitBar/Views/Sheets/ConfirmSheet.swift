import SwiftUI

struct ConfirmSheet: View {
    @EnvironmentObject var store: Store
    let confirm: Confirm

    var body: some View {
        SheetBody(title: confirm.title, message: confirm.message) {
        } actions: {
            Button(confirm.button, role: confirm.destructive ? .destructive : nil) {
                store.sheet = nil
                confirm.action()
            }
            .buttonStyle(.borderedProminent)
            .tint(confirm.destructive ? .red : .accentColor)
            .keyboardShortcut(.defaultAction)
        }
    }
}
