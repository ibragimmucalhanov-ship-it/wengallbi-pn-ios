import SwiftUI

/// Сообщение для листа о недоступности туннеля или другой ошибке подключения.
struct TunnelNotice: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

/// Честное объяснение, почему VPN-подключение недоступно в этой сборке.
struct TunnelInfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appearance: AppearanceStore
    let title: String
    let message: String

    var body: some View {
        ZStack {
            WBackground()

            VStack(spacing: 16) {
                Spacer(minLength: 12)

                ZStack {
                    Circle()
                        .fill(Theme.accentSoft)
                        .frame(width: 74, height: 74)
                    Circle()
                        .strokeBorder(Theme.accent.opacity(0.24), lineWidth: 1)
                        .frame(width: 74, height: 74)
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(Theme.accentLight)
                }

                Text(title)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.system(size: 13.5))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Статус «НЕ ЗАЩИЩЕНО» не меняется, пока соединение не установлено по-настоящему.")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 8)

                WPrimaryButton(title: "Понятно") {
                    dismiss()
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }
}
