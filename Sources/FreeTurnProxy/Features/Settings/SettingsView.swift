import SwiftUI

struct SettingsView: View {
    @AppStorage(DefaultsKeys.telemetryEnabled) private var telemetryEnabled = true
    @AppStorage(DefaultsKeys.developerMode) private var developerMode = false
    @State private var versionTapCount = 0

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

            if developerMode {
                Section {
                    NavigationLink("Разработчик") { DeveloperView() }
                }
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
                            developerMode = true
                        }
                    }
            }
        }
        .navigationTitle("Настройки")
    }
}
