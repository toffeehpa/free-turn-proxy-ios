import SwiftUI

struct DeveloperView: View {
    @ObservedObject private var proxy = ProxyManager.shared
    @AppStorage(DefaultsKeys.developerMode) private var developerMode = false
    @AppStorage(DefaultsKeys.vpnShortcutName) private var shortcutName = ""
    @AppStorage(DefaultsKeys.lastShortcutResult) private var lastResult = ""
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section("Команда VPN") {
                TextField("Название команды", text: $shortcutName)
                    .autocorrectionDisabled()
                Button("Включить VPN") { run("connect") }
                    .disabled(shortcutName.isEmpty)
                Button("Выключить VPN") { run("disconnect") }
                    .disabled(shortcutName.isEmpty)
                LabeledContent("Ответ") { Text(lastResult.isEmpty ? "-" : lastResult) }
            }

            Section("Связь с VPN") {
                LabeledContent("Локальный WG") { Text(proxy.localTunnelUp ? "есть" : "нет") }
                LabeledContent("Хендшейк") {
                    Text(proxy.localTunnelUp ? "\(proxy.localTunnelHandshakeAgeSec) с назад" : "-")
                }
                LabeledContent("Получено от клиента") { Text(formatBytes(proxy.localTunnelRxBytes)) }
            }

            Section("Диагностика") {
                LabeledContent("ID приложения") { Text("\(ErrorLogger.clientId)").textSelection(.enabled) }
                LabeledContent("ID сессии") { Text("\(ErrorLogger.shared.sessionTag)").textSelection(.enabled) }
            }

            Section {
                Button("Скрыть раздел") {
                    developerMode = false
                    dismiss()
                }
            }
        }
        .navigationTitle("Разработчик")
    }

    private func run(_ input: String) {
        openURL(ShortcutRunner.url(name: shortcutName, input: input))
    }
}
