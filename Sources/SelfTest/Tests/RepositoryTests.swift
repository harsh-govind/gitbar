import Foundation
import GitCore

func testRepositories(_ report: Report, _ fixture: Fixture) async throws {
    report.check(
        Git.webURL("git@github.com:o/r.git")?.absoluteString == "https://github.com/o/r",
        "scp URL"
    )
    report.check(
        Git.webURL("https://user@github.com/o/r.git")?.absoluteString == "https://github.com/o/r",
        "https URL"
    )
    report.check(
        Git.webURL("ssh://git@github.com:22/o/r")?.absoluteString == "https://github.com/o/r",
        "ssh URL"
    )
    report.check(
        Set(Git.discover(in: fixture.folder)) == [
            fixture.root, fixture.folder + "/clone", fixture.oddFolder,
        ],
        "discover repositories"
    )
}
