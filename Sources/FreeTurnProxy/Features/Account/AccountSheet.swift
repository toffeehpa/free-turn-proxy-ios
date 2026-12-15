import SwiftUI

struct AccountSheet: View {
    @Environment(\.dismiss) private var dismiss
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
