#if DEBUG
    import Foundation
    import GitCore

    enum DemoPullRequests {
        static var list: [PullRequest]? {
            let items = [
                pullRequest(14, "Add hourly forecast", conclusion: "SUCCESS"),
                pullRequest(13, "Cache API responses", conclusion: "FAILURE"),
                pullRequest(12, "Update dependencies", conclusion: ""),
            ]
            return try? JSONDecoder().decode(
                [PullRequest].self,
                from: JSONSerialization.data(withJSONObject: items)
            )
        }

        private static func pullRequest(_ number: Int, _ title: String, conclusion: String)
            -> [String: Any]
        {
            [
                "number": number, "title": title, "headRefName": "b", "isDraft": false,
                "url": "https://github.com", "author": ["login": "demo"],
                "statusCheckRollup": [
                    [
                        "name": "test", "conclusion": conclusion,
                        "status": conclusion.isEmpty ? "QUEUED" : "COMPLETED",
                    ]
                ],
            ]
        }
    }
#endif
