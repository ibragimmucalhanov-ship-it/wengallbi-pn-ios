import SwiftUI

/// Карточка состояния подписки на странице «Серверы».
struct SubscriptionSummaryCard: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var appearance: AppearanceStore
    let onActivate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .top, spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.accentSoft)
                        .frame(width: 38, height: 38)
                    Image(systemName: "key.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                    if let client = store.profile?.clientName, !client.isEmpty {
                        Text("Клиент: \(client)")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Theme.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 6)

                if store.hasSubscription {
                    Text(store.profile?.statusTitle ?? "Активна")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.accentLight)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Theme.accentSoft))
                        .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.20), lineWidth: 1))
                        .fixedSize()
                }
            }

            if store.hasSubscription {
                if let profile = store.profile {
                    VStack(spacing: 6) {
                        infoRow("Активна до", profile.expiresAtText ?? "—")
                        infoRow("Срок", profile.planPeriodText)
                        infoRow("Устройств", profile.devicesText)
                        infoRow("Трафик", profile.trafficText ?? "—")
                    }
                    if let updated = profile.lastUpdatedAt {
                        infoRow("Обновлено", AppDateParser.updatedAtText(updated))
                    }
                } else {
                    Text("Данные о тарифе ещё не получены. Нажмите «Обновить», чтобы запросить их с сервера.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button(action: onActivate) {
                HStack(spacing: 6) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Ввести ключ или ссылку")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Theme.accentLight)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.accentSoft)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.accent.opacity(0.22), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }

    private var title: String {
        if store.hasSubscription {
            return store.profile?.planTitle ?? "Подписка активна"
        }
        return "Подписка не настроена"
    }

    private var subtitle: String {
        guard store.hasSubscription else {
            return "Введите ключ WGL-… или прямую ссылку на подписку."
        }
        if let maskedKey = store.credentials?.maskedKey {
            return "Ключ \(maskedKey)"
        }
        return "Прямая ссылка на подписку"
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.trailing)
        }
    }
}
