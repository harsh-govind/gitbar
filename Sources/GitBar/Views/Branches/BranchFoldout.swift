import SwiftUI

struct BranchFoldout: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 0) {
            if store.isGitHub {
                Picker("", selection: $store.showsPullRequests) {
                    Text("Branches").tag(false)
                    Text("Pull requests").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding([.horizontal, .top], 10)
            }
            if store.showsPullRequests && store.isGitHub { PullRequestList() } else { BranchList() }
        }
    }
}
