import SwiftUI

/// Круглый флаг страны.
struct FlagBadge: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let location: ServerLocation
    var size: CGFloat = 36

    var body: some View {
        Text(location.flag)
            .font(.system(size: size * 0.62))
            .frame(width: size, height: size)
            .background(Circle().fill(Theme.cardDark))
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(Theme.borderStrong, lineWidth: 1))
            .accessibilityLabel(flagAccessibilityLabel)
    }

    private var flagAccessibilityLabel: String {
        location.isKnownCountry ? location.countryName : "Страна не определена"
    }
}

/// Пинг в миллисекундах или прочерк, если он не измерен.
struct PingText: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let pingMs: Int?
    var fontSize: CGFloat = 12

    var body: some View {
        if let pingMs {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(pingMs)")
                    .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.accentLight)
                Text("мс")
                    .font(.system(size: max(8, fontSize - 4.5), weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityLabel("Пинг \(pingMs) миллисекунд")
        } else {
            Text("—")
                .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textTertiary)
                .accessibilityLabel("Пинг не измерен")
        }
    }
}

/// Маленький бейдж протокола.
struct ProtocolBadge: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let proto: ServerProtocol

    var body: some View {
        Text(proto.title)
            .font(.system(size: 8.5, weight: .bold, design: .rounded))
            .tracking(0.4)
            .foregroundStyle(Theme.accentLight)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(Capsule().fill(Theme.accentSoft))
            .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.18), lineWidth: 1))
            .fixedSize()
    }
}

/// Строка списка серверов: нажатие на основную часть открывает детали,
/// кружок справа выбирает сервер.
struct ServerRow: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var appearance: AppearanceStore
    let server: VPNServer

    private var isSelected: Bool {
        store.selectedServerID == server.id
    }

    var body: some View {
        HStack(spacing: 8) {
            NavigationLink(value: server) {
                HStack(spacing: 11) {
                    FlagBadge(location: server.location, size: 36)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(server.displayTitle)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.text)
                            .lineLimit(1)

                        Text(server.detailsLine)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    PingText(pingMs: server.pingMs, fontSize: 12)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                store.select(serverID: server.id)
            } label: {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(isSelected ? Theme.accent : Theme.textTertiary.opacity(0.65))
                    .frame(width: 34, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(selectAccessibilityLabel)
        }
        .padding(.leading, 13)
        .padding(.trailing, 8)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isSelected
                            ? [Theme.accent.opacity(0.16), Theme.accent.opacity(0.035)]
                            : [Theme.cardElevated, Theme.card],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    isSelected ? Theme.accent.opacity(0.24) : Theme.border,
                    lineWidth: 1
                )
        )
    }

    private var selectAccessibilityLabel: String {
        isSelected ? "Сервер выбран" : "Выбрать сервер"
    }
}

/// Карточка сервера в блоке «Серверы рядом»: нажатие выбирает сервер.
struct NearbyServerCard: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let server: VPNServer
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            ZStack(alignment: .topTrailing) {
                HStack(spacing: 9) {
                    FlagBadge(location: server.location, size: 30)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(server.displayTitle)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.text)
                            .lineLimit(1)

                        Text(server.location.isKnownCountry ? server.location.countryName : server.host)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)

                        Text(pingText)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(server.pingMs != nil ? Theme.accentLight : Theme.textTertiary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.leading, 12)
                .padding(.trailing, isSelected ? 26 : 12)
                .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: isSelected
                                    ? [Theme.accent.opacity(0.16), Theme.accent.opacity(0.035)]
                                    : [Theme.cardElevated, Theme.card],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            isSelected ? Theme.accent.opacity(0.24) : Theme.border,
                            lineWidth: 1
                        )
                )

                if isSelected {
                    ZStack {
                        Circle()
                            .fill(Theme.accent)
                            .frame(width: 18, height: 18)
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.white)
                    }
                    .padding(.top, 8)
                    .padding(.trailing, 8)
                    .shadow(color: Theme.accent.opacity(0.45), radius: 6)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var pingText: String {
        if let ping = server.pingMs {
            return "\(ping) мс"
        }
        return "Пинг не измерен"
    }

    private var accessibilityTitle: String {
        if let ping = server.pingMs {
            return "\(server.displayTitle), \(ping) миллисекунд"
        }
        return "\(server.displayTitle), пинг не измерен"
    }
}
