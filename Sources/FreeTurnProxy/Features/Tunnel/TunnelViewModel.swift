import SwiftUI

@MainActor
final class TunnelViewModel: ObservableObject {
    let proxy = ProxyManager.shared
    let store: ConfigStore

    @Published var errorText: String?
    @Published var shareURL: URL?
    @Published var shareLink: String?
    // Тот же shareLink рендерится либо экраном с QR, либо текстовым share sheet.
    @Published var shareLinkIsQR = false

    init(store: ConfigStore = .shared) {
        self.store = store
    }

    var canConnect: Bool {
        guard let c = store.selected else { return false }
        return Validators.endpoint(c.peer)
    }

    // MARK: – Подключение

    func toggle() {
        if proxy.isRunning { proxy.stop() } else { connect() }
    }

    private func connect() {
        do {
            try TunnelController.connect()
        } catch {
            errorText = error.localizedDescription
        }
    }

    // MARK: – Поделиться

    func share(_ c: SavedConfig) {
        guard let url = store.exportFile(c) else {
            errorText = "Не удалось подготовить файл профиля"
            return
        }
        shareURL = url
    }

    // cid и wg в исходящую ссылку не проставляем — см. FreeturnLink.encode.
    func shareLinkText(_ c: SavedConfig) {
        shareLink = FreeturnLink.encode(config: c, name: c.name)
        shareLinkIsQR = false
    }

    func shareLinkQR(_ c: SavedConfig) {
        shareLink = FreeturnLink.encode(config: c, name: c.name)
        shareLinkIsQR = true
    }
}
