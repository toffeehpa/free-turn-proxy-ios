import Foundation

// Запуск команды из «Команд» через x-callback-url: итог команда возвращает
// ссылкой freeturn://shortcut?result=…, её ловит onOpenURL.
enum ShortcutRunner {
    static let callbackHost = "shortcut"

    static func url(name: String, input: String) -> URL {
        let callback = "\(FreeturnLink.scheme)://\(callbackHost)?result="
        let query = [
            ("name", name),
            ("input", "text"),
            ("text", input),
            ("x-success", callback + "success"),
            ("x-cancel", callback + "cancel"),
            ("x-error", callback + "error"),
        ].map { key, value in
            "\(key)=\(value.addingPercentEncoding(withAllowedCharacters: .urlUnreserved) ?? value)"
        }.joined(separator: "&")
        return URL(string: "shortcuts://x-callback-url/run-shortcut?\(query)")!
    }

    // К x-error «Команды» дописывают errorMessage с текстом ошибки.
    static func result(of url: URL) -> String {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let result = items.first { $0.name == "result" }?.value ?? "?"
        guard let message = items.first(where: { $0.name == "errorMessage" })?.value else { return result }
        return "\(result): \(message)"
    }

    static func record(_ url: URL) {
        let time = Date().formatted(date: .omitted, time: .standard)
        UserDefaults.standard.set("\(time) \(result(of: url))", forKey: DefaultsKeys.lastShortcutResult)
    }
}
