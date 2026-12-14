import XCTest
@testable import FreeTurnProxy

@MainActor
final class TunnelViewModelTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "test.tunnelviewmodel.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    // Store — на изолированном UserDefaults, не ConfigStore.shared, чтобы тесты
    // не трогали реальные сохранённые конфигурации пользователя.
    private func vm(store: ConfigStore? = nil) -> TunnelViewModel {
        TunnelViewModel(store: store ?? ConfigStore(defaults: defaults))
    }

    // MARK: – canConnect

    func test_canConnect_false_whenNoConfigSelected() {
        let vm = vm()
        XCTAssertFalse(vm.canConnect)
    }

    func test_canConnect_false_whenPeerInvalid() {
        let store = ConfigStore(defaults: defaults)
        let vm = vm(store: store)
        store.add(SavedConfig(name: "test", peer: "1.2.3.4"))
        XCTAssertFalse(vm.canConnect)
    }

    func test_canConnect_true_whenPeerValid() {
        let store = ConfigStore(defaults: defaults)
        let vm = vm(store: store)
        store.add(SavedConfig(name: "test", peer: "1.2.3.4:5"))
        XCTAssertTrue(vm.canConnect)
    }
}
