import SwiftUI

struct ServerDetailView: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var appearance: AppearanceStore
    let serverID: String

    var body: some View {
        ZStack {
            WBackground()

            ScrollView(showsIndicators: false) {
                if let server = store.servers.first(where: { $0.id == serverID }) {
                    content(for: server)
                } else {
                    missingView
                }
            }
        }
        .navigationTitle("Сервер")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(Theme.background.opacity(0.92), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    // MARK: - Содержимое

    private func content(for server: VPNServer) -> some View {
        VStack(spacing: 14) {
            heroCard(server)
            infoCard(server)
            linkCard(server)
            actions(server)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 24)
    }

    private func heroCard(_ server: VPNServer) -> some View {
        VStack(spacing: 10) {
            FlagBadge(location: server.location, size: 64)

            VStack(spacing: 4) {
                Text(server.displayTitle)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.center)

                if server.location.isKnownCountry && !server.location.countryName.isEmpty {
                    Text(server.location.countryName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }

                if !server.cleanedName.isEmpty && server.cleanedName != server.displayTitle {
                    Text(server.cleanedName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
            }

            HStack(spacing: 8) {
                ProtocolBadge(proto: server.proto)

                if let ping = server.pingMs {
                    HStack(spacing: 4) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text("\(ping) мс")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                    }
                    .foregroundStyle(Theme.accentLight)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.accentSoft))
                } else {
                    Text("Пинг не измерен")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .wCard(radius: 24, padding: 20)
    }

    private func infoCard(_ server: VPNServer) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Параметры")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)
                .padding(.bottom, 8)

            detailRow("Протокол", server.proto.title)
            rowDivider
            detailRow("Адрес", server.host)
            rowDivider
            detailRow("Порт", String(server.port))
            rowDivider
            detailRow("Страна", server.location.isKnownCountry ? server.location.countryName : "Не определена")
            rowDivider
            detailRow("Город", server.location.city.isEmpty ? "Не определён" : server.location.city)
            rowDivider
            detailRow("Имя в подписке", server.cleanedName.isEmpty ? "—" : server.cleanedName)
        }
        .wCard(radius: 22, padding: 16)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(Theme.border)
            .frame(height: 1)
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.trailing)
                .lineLimit(3)
                .textSelection(.enabled)
        }
        .padding(.vertical, 9)
    }

    private func linkCard(_ server: VPNServer) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Ссылка конфигурации")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)

                Spacer()

                ShareLink(item: server.rawLink) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.accentLight)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Theme.accentSoft))
                }
                .accessibilityLabel("Поделиться ссылкой")
            }

            Text(server.rawLink)
                .font(.system(size: 10.5, weight: .regular, design: .monospaced))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(4)
                .truncationMode(.middle)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .wCard(radius: 22, padding: 16)
    }

    private func actions(_ server: VPNServer) -> some View {
        let isSelected = store.selectedServerID == server.id
        return VStack(spacing: 10) {
            if isSelected {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                    Text("Сервер выбран")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Theme.accentLight)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 50)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Theme.accentSoft)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.accent.opacity(0.24), lineWidth: 1)
                )
            } else {
                WPrimaryButton(title: "Выбрать сервер", systemImage: "checkmark") {
                    store.select(serverID: server.id)
                }
            }

            Text("VPN-туннель в этой сборке не сконфигурирован: выбор сервера не подключает VPN. Подробности — в «Профиле».")
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textTertiary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        }
    }

    private var missingView: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Theme.accentLight)

            Text("Сервер не найден")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)

            Text("Возможно, подписка обновилась и этот сервер исчез из списка. Вернитесь назад и выберите другой сервер.")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
        .padding(.horizontal, 20)
        .padding(.top, 40)
    }
}
