import XCTest
@testable import FreeTurnProxy

final class ShortcutRunnerTests: XCTestCase {

    func test_url_encodesNameAndCallbacks() {
        let url = ShortcutRunner.url(name: "VPN вкл", input: "connect")
        XCTAssertEqual(url.scheme, "shortcuts")
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let value = { (name: String) in items.first { $0.name == name }?.value }
        XCTAssertEqual(value("name"), "VPN вкл")
        XCTAssertEqual(value("text"), "connect")
        XCTAssertEqual(value("x-success"), "freeturn://shortcut?result=success")
        XCTAssertEqual(value("x-error"), "freeturn://shortcut?result=error")
    }

    func test_result_success() {
        let url = URL(string: "freeturn://shortcut?result=success")!
        XCTAssertEqual(ShortcutRunner.result(of: url), "success")
    }

    func test_result_errorWithMessage() {
        let url = URL(string: "freeturn://shortcut?result=error&errorMessage=No%20VPN")!
        XCTAssertEqual(ShortcutRunner.result(of: url), "error: No VPN")
    }
}
