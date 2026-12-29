import Foundation
import GitCore

func testUpdates(_ report: Report, _ fixture: Fixture) async throws {
    report.check(
        Updates.isNewer("1.10.0", than: "1.9.2") && Updates.isNewer("2", than: "1.9"),
        "newer versions"
    )
    report.check(
        !Updates.isNewer("1.0", than: "1.0.0") && !Updates.isNewer("1.0.0", than: "1.1"),
        "same and older versions"
    )
}
