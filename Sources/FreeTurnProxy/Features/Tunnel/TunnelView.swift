import SwiftUI

struct TunnelView: View {
    @StateObject private var vm = TunnelViewModel()
    @ObservedObject private var proxy = ProxyManager.shared
    @ObservedObject private var store = ConfigStore.shared
    @ObservedObject private var captcha = CaptchaController.shared
    @State private var showServers = false
    @State private var showAccount = false
    @Environment(\.availableUpdate) private var availableUpdate
    @State private var pendingAdd: AddSource?
    @State private var showUndo = false
    @State private var showImportPicker = false
    @State private var showLinkInput = false
    @State private var linkInputText = ""
    @State private var showQRScan = false
    @State private var navPath = NavigationPath()
    // Черновики создаваемых профилей — живут только тут, до подтверждения
    // (галочка в TunnelDetailView) в ConfigStore не попадают. Ключ — id
    // черновика, тот же, что уходит в navPath как ProfileRoute.new(id:).
    @State private var pendingDrafts: [UUID: SavedConfig] = [:]
    // Ненавязчивая подсказка про новый режим подключения — только тем, кто
    // обновился с предыдущей версии (на свежей установке нечего «пробовать
    // заново», режим и так дефолтный). Флаг считается один раз на старте
    // (LaunchState), крестик гасит его насовсем.
    @AppStorage(DefaultsKeys.isUpgradedUser) private var isUpgradedUser: Bool?
    private var showNewModeHint: Bool { isUpgradedUser == true }

    // Литерал-плейсхолдер трактовался бы как LocalizedStringKey, и SwiftUI
    // автолинкует в нём голый "https://"-подобный текст синим.
    private static let linkInputPlaceholder = "freeturn://…"

    var body: some View {
        NavigationStack(path: $navPath) {
            Group {
                if store.configs.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            configsSection
                            if let c = store.selected {
                                activeConfigSection(c)
                            }
                        }
                        .padding()
                    }
                    .scrollDismissesKeyboard(.interactively)
                }
            }
            .bottomBar {
                if store.selected != nil {
                    VStack(spacing: 12) {
                        serverPicker
                        connectButton
                    }
                    .padding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAccount = true } label: {
                        Image(systemName: "person.crop.circle").font(.title2)
                            .overlay(alignment: .topTrailing) {
                                if availableUpdate != nil { UpdateDot() }
                            }
                    }
                    .accessibilityLabel("Аккаунт")
                }
            }
            .sheet(isPresented: $showAccount) {
                AccountSheet(update: availableUpdate)
            }
            .navigationDestination(for: ProfileRoute.self) { route in
                switch route {
                case .existing(let id):
                    TunnelDetailView(configID: id, isNew: false, initialDraft: store.configs.first(where: { $0.id == id }) ?? SavedConfig(name: "", peer: ""), vm: vm)
                case .new(let id):
                    TunnelDetailView(configID: id, isNew: true, initialDraft: pendingDrafts[id] ?? SavedConfig(name: "", peer: ""), vm: vm)
                        .onDisappear { pendingDrafts[id] = nil }
                }
            }
            .alert("Ошибка", isPresented: .isNotNil($vm.errorText)) {
                Button("OK") { vm.errorText = nil }
            } message: {
                Text(vm.errorText ?? "")
            }
            // Лист или алерт добавления нельзя показать, пока «Серверы» ещё закрывается.
            .sheet(isPresented: $showServers, onDismiss: {
                if let source = pendingAdd {
                    pendingAdd = nil
                    startAdd(source)
                }
            }) {
                ServersSheet(vm: vm) { pendingAdd = $0 }
            }
            .sheet(isPresented: $showQRScan) {
                FreeturnLinkScanSheet { cfg in addAndOpen(cfg) }
            }
            .fileImporter(
                isPresented: $showImportPicker,
                allowedContentTypes: [.freeturn],
                allowsMultipleSelection: false,
                onCompletion: handleImportPick
            )
            .alert("Ввести ссылку", isPresented: $showLinkInput) {
                TextField(Self.linkInputPlaceholder, text: $linkInputText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Импортировать") { importLink() }
                Button("Отмена", role: .cancel) { linkInputText = "" }
            } message: {
                Text("Вставьте ссылку freeturn://, полученную от владельца сервера")
            }
            .alert("Вернуть удалённый сервер?", isPresented: $showUndo,
                   presenting: store.lastDeleted) { _ in
                Button("Вернуть") { store.undoDelete() }
                Button("Отмена", role: .cancel) {}
            } message: { d in
                Text("«\(d.config.name)»")
            }
            // Пока открыт лист «Серверы», отмену удаления показывает он.
            .onShake { if !showServers && store.lastDeleted != nil { showUndo = true } }
            .onChange(of: store.pendingImport) { cfg in
                guard let cfg else { return }
                addAndOpen(cfg)
                store.pendingImport = nil
            }
            .onAppear {
                // Файл могли открыть до появления вью (холодный старт).
                if let cfg = store.pendingImport {
                    addAndOpen(cfg)
                    store.pendingImport = nil
                }
            }
        }
    }

    // Добавление и импорт (ссылка/QR/файл/вручную) ведут на один и тот же
    // экран, что и редактирование — без отдельного попапа с полями: там уже
    // есть всё нужное (имя, адрес, режим VPN), включая режим WG-in-WG. В
    // ConfigStore профиль попадает только по галочке на этом экране — до
    // этого момента он существует лишь как черновик здесь.
    private func addAndOpen(_ cfg: SavedConfig) {
        pendingDrafts[cfg.id] = cfg
        navPath.append(ProfileRoute.new(id: cfg.id))
    }

    private func importLink() {
        let text = linkInputText.trimmingCharacters(in: .whitespacesAndNewlines)
        linkInputText = ""
        guard !text.isEmpty else { return }
        do {
            let cfg = try FreeturnLink.parse(text, defaultName: "Импортировано по ссылке")
            addAndOpen(cfg)
        } catch {
            vm.errorText = error.localizedDescription
        }
    }

    private func handleImportPick(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let cfg = try ConfigCodec.parse(contentsOf: url)
                addAndOpen(cfg)
            } catch {
                vm.errorText = error.localizedDescription
            }
        case .failure(let error):
            vm.errorText = error.localizedDescription
        }
    }

    // MARK: – Статус и подключение

    private func activeConfigSection(_ c: SavedConfig) -> some View {
        VStack(spacing: 14) {
            statusRow(color: statusColor, text: statusMessage)

            if proxy.state == .connected {
                statsBlock
                amneziaHint
            }
        }
    }

    private var serverPicker: some View {
        Menu {
            Picker("Сервер", selection: selectedServer) {
                ForEach(store.configs) { c in
                    Text(c.name).tag(Optional(c.id))
                }
            }
            .disabled(proxy.isRunning)
            Divider()
            Button("Управление серверами") { showServers = true }
        } label: {
            HStack(spacing: 6) {
                Text(store.selected?.name ?? "")
                Image(systemName: "chevron.up.chevron.down").font(.footnote)
            }
            .frame(maxWidth: .infinity)
        }
        // Меню раскрывается вверх от кнопки и без .fixed перевернуло бы порядок серверов.
        .menuOrder(.fixed)
        .menuStyle(.button)
        .glassButtonStyle()
        .controlSize(.large)
    }

    private var selectedServer: Binding<UUID?> {
        Binding(get: { store.selectedID }, set: { if let id = $0 { store.select(id) } })
    }

    @ViewBuilder
    private var connectButton: some View {
        if captcha.pendingURL != nil {
            // Во время капчи: «отключиться» ужимается в кружок-стоп, а
            // «Показать капчу» занимает оставшееся место справа.
            HStack(spacing: 12) {
                Button { vm.toggle() } label: {
                    Image(systemName: "stop.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .background(Color.red, in: Circle())
                }
                .buttonStyle(.plain)

                Button { captcha.reopen() } label: {
                    Label("Показать капчу", systemImage: "checkmark.shield")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.orange)
            }
        } else {
            Button { vm.toggle() } label: {
                Label(
                    proxy.isRunning ? "Отключиться" : "Подключиться",
                    systemImage: proxy.isRunning ? "stop.fill" : "play.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(proxy.isRunning ? .red : .blue)
            .disabled(!vm.canConnect && !proxy.isRunning)
        }
    }

    private func statusRow(color: Color, text: String) -> some View {
        HStack(spacing: 10) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var statusColor: Color {
        switch proxy.state {
        case .connected:                                            return .green
        case .connecting, .captcha, .retryBackoff, .waitingNetwork: return .yellow
        case .error:                                                return .red
        case .idle:                                                 return .secondary.opacity(0.4)
        }
    }

    private var statusMessage: String {
        switch proxy.state {
        case .connecting: return "Подключение..."
        case .connected:  return "Подключено"
        case .captcha:    return "Нужно решить капчу"
        case .retryBackoff:
            let s = proxy.retryBackoffSeconds
            return "Переподключаемся через \(s > 1 ? s : 1) с" // чтобы на нуле не фликерило
        case .waitingNetwork: return "Ждём сеть"
        case .error:      return "Ошибка"
        case .idle:       return "Не подключено"
        }
    }

    private var statsBlock: some View {
        VStack(spacing: 6) {
            Divider()
            HStack {
                statCell(icon: "arrow.trianglehead.branch", label: "Стримы",
                         stat: "\(proxy.connectedStreams)/\(proxy.totalStreams)", substat: "стримов")
                Divider().frame(height: 36)
                statCell(icon: "arrow.up", label: "Отправлено",
                         stat: formatRate(proxy.txRateBytesPerSec), substat: formatBytes(proxy.txTotalBytes))
                Divider().frame(height: 36)
                statCell(icon: "arrow.down", label: "Получено",
                         stat: formatRate(proxy.rxRateBytesPerSec), substat: formatBytes(proxy.rxTotalBytes))
            }
        }
    }

    private func statCell(icon: String, label: String, stat: String, substat: String) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon).foregroundStyle(.blue).font(.caption)
                Text(stat).font(.subheadline.bold()).monospacedDigit()
            }
            Text(substat).font(.caption2).foregroundStyle(.secondary).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
    }

    private var amneziaHint: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()
            hintRow("Если конфига AmneziaWG/WireGuard ещё нет, его можно сгенерировать в деталях этого профиля.")
            hintRow("Конфиг уже есть? Просто откройте AmneziaWG/WireGuard и включите VPN.")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func hintRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: – Saved configs

    private func startAdd(_ source: AddSource) {
        switch source {
        case .manual: addAndOpen(SavedConfig(name: "", peer: ""))
        case .link:   showLinkInput = true
        case .qr:     showQRScan = true
        case .file:   showImportPicker = true
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if #available(iOS 17, *) {
            ContentUnavailableView {
                Label("Нет серверов", systemImage: "server.rack")
            } actions: {
                addFirstServer
            }
        } else {
            VStack(spacing: 16) {
                Image(systemName: "server.rack")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text("Нет серверов").font(.title2.bold())
                addFirstServer
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var addFirstServer: some View {
        AddServerMenu(onSelect: startAdd) { Text("Добавить сервер") }
            .menuStyle(.button)
            .buttonStyle(.borderedProminent)
    }

    private var configsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if showNewModeHint { newModeHintBubble }
            if store.showShakeHint { shakeHintBubble }
        }
        .animation(.default, value: store.showShakeHint)
    }

    // Подсказка про новый режим подключения — в отличие от shakeHintBubble не
    // скрывается сама по себе, только по нажатию на крестик, и после этого
    // не появляется больше никогда (флаг в UserDefaults).
    private var newModeHintBubble: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
            Text("Попробуйте новый режим подключения к WG/AWG с улучшенной стабильностью")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button {
                withAnimation { isUpgradedUser = false }
            } label: {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .foregroundStyle(.white)
        .background(Color.blue, in: RoundedRectangle(cornerRadius: 10))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // Разовая подсказка про шейк-отмену удаления, авто-скрытие через ~4с.
    private var shakeHintBubble: some View {
        HStack(spacing: 8) {
            Image(systemName: "iphone.gen3.radiowaves.left.and.right")
            Text("Удаление можно отменить, потряхнув телефон")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(10)
        .foregroundStyle(.white)
        .background(Color.blue, in: RoundedRectangle(cornerRadius: 10))
        .transition(.move(edge: .top).combined(with: .opacity))
        .task {
            try? await Task.sleep(for: .seconds(4))
            withAnimation { store.dismissShakeHint() }
        }
    }
}

// Пункт навигации к TunnelDetailView: существующий профиль (id уже в
// ConfigStore) или черновик нового (id только в TunnelView.pendingDrafts,
// пока пользователь не подтвердит создание галочкой).
enum ProfileRoute: Hashable {
    case existing(UUID)
    case new(id: UUID)
}

private extension View {
    // safeAreaBar на iOS 26 сам продлевает scroll edge effect под кнопку,
    // на старых системах подложку даёт материал бара.
    @ViewBuilder
    func bottomBar<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: .bottom) { content() }
        } else {
            safeAreaInset(edge: .bottom) { content().background(.bar) }
        }
    }

    @ViewBuilder
    func glassButtonStyle() -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glass)
        } else {
            buttonStyle(.bordered)
        }
    }
}
