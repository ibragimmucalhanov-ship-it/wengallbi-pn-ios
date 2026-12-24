import SwiftUI

/// Компактное «окошко» с двумя действиями: «Обновить подписку» и «Пинг».
/// Используется в шапке блока «Серверы» на главной и на странице «Серверы».
struct CompactActionWindow: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var appearance: AppearanceStore

    private var isBusy: Bool {
        store.isRefreshing || store.isPinging
    }

    var body: some View {
        VStack(spacing: 0) {
            actionRow(
                title: "Обновить подписку",
                systemImage: "arrow.clockwise",
                isActive: store.isRefreshing,
                isDisabled: isBusy
            ) {
                Task { await store.refreshSubscription() }
            }

            Rectangle()
                .fill(Theme.border)
                .frame(height: 1)

            actionRow(
                title: "Пинг",
                systemImage: "bolt.fill",
                isActive: store.isPinging,
                isDisabled: isBusy
            ) {
                Task { await store.pingAll() }
            }
        }
        .frame(width: 166)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.28), radius: 14, x: 0, y: 8)
    }

    private func actionRow(
        title: String,
        systemImage: String,
        isActive: Bool,
        isDisabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let hint = isActive ? "Выполняется" : "Нажмите, чтобы выполнить"
        return Button(action: action) {
            HStack(spacing: 7) {
                Group {
                    if isActive {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(Theme.accent)
                    } else {
                        Image(systemName: systemImage)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.accent)
                    }
                }
                .frame(width: 14, height: 14)

                Text(title)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled && !isActive ? 0.5 : 1)
        .accessibilityLabel(title)
        .accessibilityHint(hint)
    }
}
