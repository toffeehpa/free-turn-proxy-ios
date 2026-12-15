import SwiftUI

struct ServersSheet: View {
    @ObservedObject var vm: TunnelViewModel
    let onAdd: (AddSource) -> Void
    @ObservedObject private var store = ConfigStore.shared
    @ObservedObject private var proxy = ProxyManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showUndo = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.configs) { c in
                    Group {
                        if isLocked(c) {
                            row(c)
                        } else {
                            NavigationLink(value: c.id) { row(c) }
                        }
                    }
                    .contextMenu { actions(c) }
                    .swipeActions {
                        if !isLocked(c) {
                            Button(role: .destructive) { store.delete(c) } label: {
                                Label("Удалить", systemImage: "trash")
                            }
                        }
                    }
                }
                .onMove { store.move(fromOffsets: $0, toOffset: $1) }
            }
            .navigationTitle("Серверы")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: UUID.self) { id in
                TunnelDetailView(configID: id, isNew: false, initialDraft: store.configs.first(where: { $0.id == id }) ?? SavedConfig(name: "", peer: ""), vm: vm)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
                ToolbarItem(placement: .primaryAction) {
                    AddServerMenu(onSelect: { onAdd($0); dismiss() }) {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Добавить сервер")
                    .disabled(proxy.isRunning)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
            .sheet(isPresented: .isNotNil($vm.shareURL)) {
                if let url = vm.shareURL { ShareSheet(items: [url]) }
            }
            .sheet(isPresented: .isNotNil($vm.shareLink)) {
                if let link = vm.shareLink {
                    if vm.shareLinkIsQR { FreeturnLinkShareView(link: link) }
                    else { ShareSheet(items: [link]) }
                }
            }
            .alert("Вернуть удалённый сервер?", isPresented: $showUndo,
                   presenting: store.lastDeleted) { _ in
                Button("Вернуть") { store.undoDelete() }
                Button("Отмена", role: .cancel) {}
            } message: { d in
                Text("«\(d.config.name)»")
            }
            .onShake { if store.lastDeleted != nil { showUndo = true } }
        }
    }

    // Подключённый сервер правится и удаляется только после отключения.
    private func isLocked(_ c: SavedConfig) -> Bool {
        proxy.isRunning && store.selectedID == c.id
    }

    private func row(_ c: SavedConfig) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(c.name)
            Text(c.peer).font(.caption.monospaced()).foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.middle)
        }
    }

    @ViewBuilder
    private func actions(_ c: SavedConfig) -> some View {
        Menu {
            Button { vm.share(c) } label: { Label("Файл", systemImage: "doc") }
            Button { vm.shareLinkText(c) } label: { Label("Ссылка", systemImage: "link") }
            Button { vm.shareLinkQR(c) } label: { Label("QR-код", systemImage: "qrcode") }
        } label: {
            Label("Поделиться", systemImage: "square.and.arrow.up")
        }
        if !isLocked(c) {
            Button(role: .destructive) { store.delete(c) } label: {
                Label("Удалить", systemImage: "trash")
            }
        }
    }
}

enum AddSource { case manual, link, qr, file }

struct AddServerMenu<Content: View>: View {
    let onSelect: (AddSource) -> Void
    @ViewBuilder let label: () -> Content

    var body: some View {
        Menu {
            Button { onSelect(.manual) } label: { Label("Настроить вручную", systemImage: "square.and.pencil") }
            Button { onSelect(.link) } label: { Label("Ввести ссылку", systemImage: "link") }
            Button { onSelect(.qr) } label: { Label("Сканировать QR", systemImage: "qrcode.viewfinder") }
            Button { onSelect(.file) } label: { Label("Загрузить файл", systemImage: "doc.badge.plus") }
        } label: {
            label()
        }
    }
}
