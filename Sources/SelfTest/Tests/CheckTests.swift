import Foundation
import GitCore

func testChecks(_ report: Report, _ fixture: Fixture) async throws {
    let pass =
        #"{"name":"build","status":"COMPLETED","conclusion":"SUCCESS","startedAt":"2026-01-01T00:00:00Z"}"#
    let busy =
        #"{"name":"lint","status":"IN_PROGRESS","conclusion":"","startedAt":"2026-01-01T00:00:00Z"}"#
    let fail = #"{"context":"deploy","state":"FAILURE"}"#
    let rerun =
        #"{"name":"build","status":"COMPLETED","conclusion":"FAILURE","startedAt":"2025-12-31T00:00:00Z"}"#
    report.check(
        try pulls("")[0].checks.state == .none && pulls(pass)[0].checks.state == .passed
            && pulls(pass + "," + busy)[0].checks.state == .running,
        "check states"
    )
    report.check(
        try pulls(pass + "," + fail)[0].checks.failed == ["deploy"]
            && pulls(pass + "," + rerun)[0].checks.state == .passed,
        "failed checks and re-runs"
    )
    var watch = CheckWatch()
    report.check(
        watch.update("r", try pulls(pass), author: "me").isEmpty,
        "no alert for checks that were already done"
    )
    report.check(
        watch.update("r", try pulls(pass + "," + busy), author: "me").isEmpty
            && watch.repositories == ["r"],
        "running checks are watched"
    )
    report.check(
        watch.update("r", try pulls(pass + "," + fail), author: "me").map(\.number) == [1]
            && watch.repositories.isEmpty,
        "one alert when mine finish"
    )
}
