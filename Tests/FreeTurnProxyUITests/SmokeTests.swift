import XCTest

final class SmokeTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        // Пропускаем алерт "Сбор технических данных" при первом запуске.
        app.launchArguments = ["-telemetry_onboarded", "1"]
        app.launch()
    }

    override func tearDown() {
        app.terminate()
        app = nil
        super.tearDown()
    }

    // MARK: – Навигация

    func test_accountSheetRows() {
        openAccount()
        XCTAssertTrue(app.buttons["Логи"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Справка"].exists)
    }

    // MARK: – Туннель: без конфигурации

    func test_noConfig_connectButtonAbsent() {
        // Кнопка «Подключиться» рендерится только при наличии выбранного профиля.
        XCTAssertFalse(app.buttons["Подключиться"].exists)
    }

    // MARK: – Туннель: меню «+»

    func test_addMenu_showsExpectedItems() {
        let addButton = app.buttons["Добавить сервер"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 3))
        addButton.tap()
        XCTAssertTrue(app.buttons["Настроить вручную"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Ввести ссылку"].exists)
        XCTAssertTrue(app.buttons["Сканировать QR"].exists)
        XCTAssertTrue(app.buttons["Загрузить файл"].exists)
    }

    // MARK: – Логи

    func test_logs_settingsButtonOpensSheet() {
        openAccount()
        app.buttons["Логи"].tap()
        // Ждём навигационный заголовок.
        let title = app.navigationBars["Логи"]
        XCTAssertTrue(title.waitForExistence(timeout: 3))

        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 3))
        gear.tap()

        // Шит настроек логов: ждём тумблер.
        let toggle = app.switches.matching(NSPredicate(
            format: "label CONTAINS[cd] 'между подключениями'")).firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
    }

    // MARK: – Настройки

    func test_settings_telemetryToggleVisible() {
        openAccount()
        app.buttons["Настройки"].tap()
        let toggle = app.switches.matching(NSPredicate(
            format: "label CONTAINS[cd] 'диагностику'")).firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
    }

    // MARK: – Помощь

    func test_help_firstFAQQuestionVisible() {
        openAccount()
        app.buttons["Справка"].tap()
        let first = app.staticTexts["Как работает приложение?"]
        XCTAssertTrue(first.waitForExistence(timeout: 3))
    }

    func test_help_groupButtonVisible() {
        openAccount()
        let group = app.staticTexts["Группа проекта"]
        XCTAssertTrue(group.waitForExistence(timeout: 3))
    }

    private func openAccount() {
        let account = app.buttons["Аккаунт"]
        XCTAssertTrue(account.waitForExistence(timeout: 3))
        account.tap()
    }
}
