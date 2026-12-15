import SwiftUI

struct AccountSheet: View {
    let update: UpdateChecker.Update?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    private let groupURL = URL(string: "https://t.me/+n0K5nDUXU1sxOWVh")!

    var body: some View {
        NavigationStack {
            List {
                // Аккаунтов VK на iOS пока нет: строка на месте, но не нажимается.
                Section {
                    Label("Аккаунты VK", systemImage: "person.crop.circle")
                }
                .disabled(true)

                Section {
                    if let update {
                        Button {
                            openURL(UpdateChecker.installURL(for: update.downloadURL,
                                                             inLiveContainer: UpdateChecker.inLiveContainer))
                        } label: {
                            HStack {
                                Text("Обновление FreeTurn")
                                Spacer()
                                Text(update.version).foregroundStyle(.secondary)
                                UpdateDot()
                            }
                        }
                    }
                    NavigationLink("Логи") { LogsView() }
                    NavigationLink("Справка") { HelpView() }
                }

                Section {
                    Link(destination: groupURL) {
                        Label {
                            Text("Группа проекта")
                        } icon: {
                            Image("TelegramLogo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 22, height: 22)
                        }
                    }
                    NavigationLink("Настройки") { SettingsView() }
                }
            }
            .navigationTitle("Аккаунт")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}

// Красная точка, как у обновлений в App Store: обновление всегда одно, число не нужно.
struct UpdateDot: View {
    var body: some View {
        Circle().fill(.red).frame(width: 10, height: 10)
    }
}
