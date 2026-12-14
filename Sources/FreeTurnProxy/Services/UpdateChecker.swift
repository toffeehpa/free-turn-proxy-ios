import Foundation

enum UpdateChecker {
    // URL apps.json зависит от таргета (bundle id).
    private static var appsJSONURL: URL {
        let isTest = Bundle.main.bundleIdentifier == "com.freeturn.proxy.testing"
        let branch = isTest ? "testing" : "main"
        return URL(string: "https://raw.githubusercontent.com/toffeehpa/free-turn-proxy-ios/\(branch)/apps.json")!
    }

    // Текущая версия приложения.
    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    }

    struct Update: Equatable {
        let version: String
        let downloadURL: URL
    }

    // Асинхронно получает последнюю версию из apps.json.
    // Возвращает её, если она новее текущей и не скрыта, иначе nil.
    static func fetchUpdate() async -> Update? {
        guard let (data, _) = try? await URLSession.shared.data(from: appsJSONURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let apps = json["apps"] as? [[String: Any]],
              let app = apps.first,
              let latest = app["version"] as? String,
              let download = (app["downloadURL"] as? String).flatMap({ URL(string: $0) }) else { return nil }
        guard isNewer(latest, than: currentVersion),
              latest != UserDefaults.standard.string(forKey: DefaultsKeys.dismissedUpdateVersion) else { return nil }
        return Update(version: latest, downloadURL: download)
    }

    static func dismiss(_ version: String) {
        UserDefaults.standard.set(version, forKey: DefaultsKeys.dismissedUpdateVersion)
    }

    // LiveContainer выставляет LC_HOME_PATH каждому запущенному в нём приложению.
    static var inLiveContainer: Bool { getenv("LC_HOME_PATH") != nil }

    // LiveContainer не ставит приложения по ссылке из запущенного в нём
    // приложения: переключаемся в его интерфейс, обновление ставится из источника.
    static func installURL(for download: URL, inLiveContainer: Bool) -> URL {
        if inLiveContainer {
            return URL(string: "livecontainer://livecontainer-launch?bundle-name=ui")!
        }
        // Только unreserved из RFC 3986: alphanumerics включает и не-ASCII буквы.
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        let encoded = download.absoluteString.addingPercentEncoding(withAllowedCharacters: allowed) ?? download.absoluteString
        return URL(string: "sidestore://install?url=\(encoded)")!
    }

    // Сравнение semver: возвращает true если a > b.
    static func isNewer(_ a: String, than b: String) -> Bool {
        let av = components(a)
        let bv = components(b)
        let len = max(av.count, bv.count)
        for i in 0 ..< len {
            let ai = i < av.count ? av[i] : 0
            let bi = i < bv.count ? bv[i] : 0
            if ai != bi { return ai > bi }
        }
        return false
    }

    // Теги бывают с префиксом: "v1.6.2".
    private static func components(_ v: String) -> [Int] {
        (v.hasPrefix("v") ? v.dropFirst() : Substring(v)).split(separator: ".").compactMap { Int($0) }
    }
}
