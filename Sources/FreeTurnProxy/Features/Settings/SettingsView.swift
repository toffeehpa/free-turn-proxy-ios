import SwiftUI

struct SettingsView: View {
    @AppStorage(DefaultsKeys.telemetryEnabled) private var telemetryEnabled = true

    // Скрытая диагностика: 5 тапов по версии показывают ID приложения и
    // сессии - те же, что уходят с логами в телеметрию, их сверяют при
    // разборе жалобы.
    @State private var versionTapCount = 0
    @State private var showDiagnosticIDs = false

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        List {
            Section {
                Toggle("Отправлять диагностику", isOn: $telemetryEnabled)
                    .tint(.green)
            } footer: {
                Text("Анонимные технические логи помогают находить и исправлять сбои подключения. Личные данные не передаются.")
            }

            Section {
                Link("GitHub", destination: URL(string: "https://github.com/toffeehpa/free-turn-proxy-ios")!)
            } footer: {
                Text("FreeTurn \(version)")
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
                    .onTapGesture {
                        versionTapCount += 1
                        if versionTapCount >= 5 {
                            versionTapCount = 0
                            showDiagnosticIDs = true
                        }
                    }
            }
        }
        .navigationTitle("Настройки")
        .alert("Диагностика", isPresented: $showDiagnosticIDs) {
            Button("Скопировать") { UIPasteboard.general.string = diagnosticIDsText }
            Button("OK") {}
        } message: {
            Text(diagnosticIDsText)
        }
    }

    private var diagnosticIDsText: String {
        "ID приложения: \(ErrorLogger.clientId)\nID сессии: \(ErrorLogger.shared.sessionTag)"
    }
}
