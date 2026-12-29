struct Confirm {
    var title: String, message: String, button: String
    var destructive = true
    var action: @MainActor () -> Void
}
