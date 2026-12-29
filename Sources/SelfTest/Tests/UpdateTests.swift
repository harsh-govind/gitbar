import CryptoKit
import Foundation
import GitCore

func testUpdates(_ report: Report, _ fixture: Fixture) async throws {
    report.check(
        Version("1.10.0") > Version("1.9.2") && Version("2") > Version("1.9"),
        "newer versions"
    )
    report.check(
        Version("1.0") == Version("1.0.0") && Version("1.0.0") < Version("1.1"),
        "same and older versions"
    )

    let key = Curve25519.Signing.PrivateKey()
    let publicKey = key.publicKey.rawRepresentation.base64EncodedString()
    let archive = Data("app".utf8)
    let manifest = try UpdateManifest.sign(version: "2.0.0", archive: archive, key: key)
    report.check(manifest.isSigned(by: publicKey) && manifest.matches(archive), "signed update")
    report.check(!manifest.matches(Data("other".utf8)), "a changed download is refused")
    report.check(!manifest.isSigned(by: Updates.publicKey), "another key is refused")

    let renamed = UpdateManifest(
        version: "9.0.0",
        sha256: manifest.sha256,
        signature: manifest.signature
    )
    let swapped = UpdateManifest(
        version: "2.0.0",
        sha256: UpdateManifest.hash(Data("other".utf8)),
        signature: manifest.signature
    )
    report.check(
        !renamed.isSigned(by: publicKey) && !swapped.isSigned(by: publicKey),
        "an edited update is refused"
    )
}
