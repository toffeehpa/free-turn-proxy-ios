import XCTest
@testable import FreeTurnProxy

final class UpdateCheckerTests: XCTestCase {

    func test_isNewer_basic() {
        XCTAssertTrue(UpdateChecker.isNewer("1.2.3", than: "1.2.2"))
        XCTAssertFalse(UpdateChecker.isNewer("1.2.2", than: "1.2.3"))
    }

    func test_isNewer_equal_isFalse() {
        XCTAssertFalse(UpdateChecker.isNewer("1.2.3", than: "1.2.3"))
        XCTAssertFalse(UpdateChecker.isNewer("0.0.0", than: "0.0.0"))
    }

    func test_isNewer_numericCompare_not_lexical() {
        XCTAssertTrue(UpdateChecker.isNewer("1.10.0", than: "1.9.9"))
        XCTAssertFalse(UpdateChecker.isNewer("1.9.9", than: "1.10.0"))
    }

    func test_isNewer_missingTrailingComponentIsZero() {
        XCTAssertTrue(UpdateChecker.isNewer("1.2.1", than: "1.2"))
        XCTAssertFalse(UpdateChecker.isNewer("1.2", than: "1.2.1"))
        XCTAssertFalse(UpdateChecker.isNewer("1.2", than: "1.2.0"))
    }

    func test_isNewer_majorBump() {
        XCTAssertTrue(UpdateChecker.isNewer("2.0.0", than: "1.99.99"))
    }

    func test_installURL_sideStore_encodesIPA() {
        let ipa = URL(string: "https://github.com/a/b/releases/download/1.8.0/FreeTurnProxy.ipa")!
        let url = UpdateChecker.installURL(for: ipa, inLiveContainer: false)
        XCTAssertEqual(url.scheme, "sidestore")
        XCTAssertEqual(url.host, "install")
        let item = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first
        XCTAssertEqual(item?.name, "url")
        XCTAssertEqual(item?.value, ipa.absoluteString)
    }

    func test_installURL_liveContainer_opensUI() {
        let ipa = URL(string: "https://example.com/a.ipa")!
        XCTAssertEqual(UpdateChecker.installURL(for: ipa, inLiveContainer: true).absoluteString,
                       "livecontainer://livecontainer-launch?bundle-name=ui")
    }

    func test_isNewer_vPrefix() {
        XCTAssertFalse(UpdateChecker.isNewer("v1.6.2", than: "1.7.0"))
        XCTAssertTrue(UpdateChecker.isNewer("v1.8.0", than: "1.7.0"))
    }
}
