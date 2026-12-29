import Foundation
import GitCore

enum Sheet {
    case newBranch(from: String?, label: String)
    case rename(Branch)
    case deleteBranch(Branch)
    case switching(Branch)
    case merge(MergeMode, from: Branch? = nil)
    case clone
    case create(String)
    case publishRepo, repoSettings, appSettings
    case tag(Commit)
    case coAuthor
    case tidy([Commit], squash: Set<String>)
    case confirm(Confirm)

    var width: CGFloat {
        if case .tidy = self { Layout.wideSheetWidth } else { Layout.sheetWidth }
    }
}
