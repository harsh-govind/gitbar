import Foundation

extension String {
    var branchName: String {
        trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "-")
    }
}
