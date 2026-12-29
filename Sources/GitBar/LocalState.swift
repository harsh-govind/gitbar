import SwiftUI

/// SwiftUI's `State` struct. Newer SDKs also declare `@State` as a macro whose plugin only ships
/// with full Xcode; going through an alias lets the app build with just the Command Line Tools.
typealias LocalState = SwiftUI.State
