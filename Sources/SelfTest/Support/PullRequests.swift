import Foundation
import GitCore

func pulls(_ checks: String) throws -> [PullRequest] {
    let list = [pullRequest(1, by: "me", checks), pullRequest(2, by: "other", checks)]
    return try JSONDecoder().decode(
        [PullRequest].self,
        from: Data("[\(list.joined(separator: ","))]".utf8)
    )
}

private func pullRequest(_ number: Int, by author: String, _ checks: String) -> String {
    #"{"number":\#(number),"title":"T","headRefName":"b","isDraft":false,"url":"https://x","author":{"login":"\#(author)"},"statusCheckRollup":[\#(checks)]}"#
}
