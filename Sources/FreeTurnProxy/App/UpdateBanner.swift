import SwiftUI

struct UpdateBanner: View {
    let update: UpdateChecker.Update
    let onDismiss: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 12) {
            Label("Доступна версия \(update.version)", systemImage: "arrow.down.circle.fill")
                .font(.subheadline.bold())
                .foregroundStyle(.white)

            Spacer(minLength: 8)

            Button("Обновить") {
                openURL(UpdateChecker.installURL(for: update.downloadURL,
                                                 inLiveContainer: UpdateChecker.inLiveContainer))
            }
            .font(.subheadline.bold())
            .foregroundStyle(.white)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue)
    }
}
