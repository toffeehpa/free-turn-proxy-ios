import SwiftUI

struct HelpView: View {

    // Скрытая диагностика: 5 тапов по версии показывают ID приложения и
    // сессии — те же, что уходят с логами в телеметрию, полезно сверить
    // при разборе жалобы.
    @State private var versionTapCount = 0
    @State private var showDiagnosticIDs = false

    private let faq: [(q: String, a: String)] = [
        ("Как работает приложение?",
         "Оно устанавливает соединение с сервером, на котором работает VPN, через VK-звонок. Это соединение возможно даже когда включены белые списки интернета. Подробнее: https://github.com/samosvalishe/free-turn-proxy"),
        ("Я подключился, но зарубежные сервисы всё еще блокируются. Что делать?",
         "Это приложение не VPN. Подключение само по себе ничего не разблокирует, а лишь позволяет установить соединение с сервером, на котором работает VPN. Для того, чтобы разблокировать сервисы, нужно подключиться к этому VPN, предварительно настроив его. Для этого откройте нужный сервер в «Управление серверами», раздел «VPN подключение»."),
        ("С чего начать?",
         "1. Нажмите «Добавить сервер» или «+» в «Управление серверами» и введите ссылку или отсканируйте QR-код от владельца сервера, загрузите файл профиля либо настройте подключение вручную.\n2. Откройте добавленный сервер в «Управление серверами», раздел «VPN подключение»: отсканируйте QR-код с конфигурацией вашего VPN-сервера и откройте готовый файл в AmneziaWG/WireGuard через кнопку «Поделиться» (либо сохраните файл и импортируйте его вручную).\n3. Включите подключение к новому конфигу в AmneziaWG/WireGuard."),
        ("VPN не работает или перестал работать",
         "Проверьте: на главном экране горит зелёная точка; адрес сервера и ключ введены без ошибок; подключение в AmneziaWG/WireGuard включено; на телефоне есть обычный интернет. Если всё верно, выключите и снова включите всё. Если это не помогло, напишите в группу проекта."),
        ("Нужно ли держать приложение открытым?",
         "После того как на главном экране высветилось «Подключено», приложение можно свернуть")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(faq.indices, id: \.self) { i in
                    DisclosureGroup {
                        Text(faq[i].a)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 6)
                    } label: {
                        Text(faq[i].q)
                            .font(.subheadline.bold())
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 10)
                    Divider()
                }

                HStack(spacing: 6) {
                    Text("Версия \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")")
                        .onTapGesture {
                            versionTapCount += 1
                            if versionTapCount >= 5 {
                                versionTapCount = 0
                                showDiagnosticIDs = true
                            }
                        }
                    Text("·")
                    Link("GitHub", destination: URL(string: "https://github.com/toffeehpa/free-turn-proxy-ios")!)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            }
            .padding()
        }
        .navigationTitle("Справка")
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
