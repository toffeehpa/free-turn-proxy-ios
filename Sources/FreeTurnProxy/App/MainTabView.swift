import SwiftUI

struct MainTabView: View {
    @ObservedObject private var captcha = CaptchaController.shared
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(DefaultsKeys.telemetryOnboarded) private var onboarded = false
    @State private var showRefreshBanner = false
    @State private var availableUpdate: UpdateChecker.Update?

    var body: some View {
        VStack(spacing: 0) {
            if showRefreshBanner {
                RefreshReminderBanner(onDismiss: {
                    RefreshReminder.dismissBanner()
                    showRefreshBanner = false
                })
            }

            // Captcha-оверлей — отдельный слой ZStack поверх экрана, а не .overlay
            // внутри него: так тапы по фону не конкурируют с жестами навигации.
            ZStack {
                TunnelView()
                    .environment(\.availableUpdate, availableUpdate)

                if captcha.isPresented, let url = captcha.pendingURL {
                    CaptchaSolveView(url: url) {
                        withAnimation(.easeInOut(duration: 0.2)) { captcha.isPresented = false }
                    }
                }
            }
        }
        .onAppear { refreshChecks() }
        .onChange(of: scenePhase) { phase in
            // Приложение живёт сутками в фоне (AudioKeepAlive) — onAppear
            // отрабатывает один раз за весь срок жизни процесса, поэтому
            // периодика напоминания и проверка обновлений держатся на
            // возврате в форграунд, а не только на первом запуске.
            if phase == .active { refreshChecks() }
        }
        .alert("Сбор технических данных", isPresented: Binding(
            get: { !onboarded },
            set: { if !$0 { onboarded = true } }
        )) {
            Button("Понятно") { onboarded = true }
        } message: {
            Text("Приложение анонимно отправляет технические логи подключения. Это помогает находить и исправлять сбои. Личные данные не передаются.\n\nОтключить можно в настройках.")
        }
    }

    private func refreshChecks() {
        showRefreshBanner = RefreshReminder.onForeground()
        Task { availableUpdate = await UpdateChecker.fetchUpdate() }
    }
}
