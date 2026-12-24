import SwiftUI
import Foundation

struct ProfileView: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var vpn: VPNController
    @EnvironmentObject private var appearance: AppearanceStore

    @AppStorage("speedtest_download_url") private var speedtestDownloadURL = ""
    @AppStorage("speedtest_upload_url") private var speedtestUploadURL = ""

    let onActivate: () -> Void

    @State private var tunnelNotice: TunnelNotice?
    @State private var showResetConfirmation = false

    private static let siteURL = URL(string: "https://wengallbi.pro")!
    private static let telegramURL = URL(string: "https://t.me/wengallbipn")!

    var body: some View {
        ZStack {
            WBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    subscriptionCard
                    connectionCard
                    AppearanceSettingsCard()
                    speedtestCard
                    aboutCard
                    resetButton
                    footer
                    linksCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 18)
            }
        }
        .sheet(item: $tunnelNotice) { notice in
            TunnelInfoSheet(title: notice.title, message: notice.message)
                .environmentObject(appearance)
        }
        .confirmationDialog(
            "Удалить подписку и данные?",
            isPresented: $showResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Удалить", role: .destructive) {
                store.resetAll()
                Task { await vpn.reset() }
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Ключ активации, ссылка на подписку, серверы и результаты пинга будут удалены с устройства.")
        }
    }

    // MARK: - Заголовок

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Профиль")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)
            Text("Подписка, оформление, соединение и Speedtest")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Подписка

    private var subscriptionCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            sectionTitle("ПОДПИСКА", systemImage: "key.fill")

            if store.hasSubscription {
                if let profile = store.profile {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(profile.planTitle)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.text)
                                .fixedSize(horizontal: false, vertical: true)
                            if let client = profile.clientName, !client.isEmpty {
                                Text("Клиент: \(client)")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }

                        Spacer(minLength: 8)

                        Text(profile.statusTitle)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.accentLight)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Theme.accentSoft))
                            .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.20), lineWidth: 1))
                            .fixedSize()
                    }

                    infoRow("Тариф", tariffText(profile))
                    infoRow("Активна до", profile.expiresAtText ?? "—")
                    infoRow("Срок", profile.planPeriodText)
                    infoRow("Устройств", profile.devicesText)
                    infoRow("Трафик", profile.trafficText ?? "—")
                    if let updated = profile.lastUpdatedAt {
                        infoRow("Обновлено", AppDateParser.updatedAtText(updated))
                    }
                } else {
                    Text("Подписка активна. Данные о тарифе ещё не получены — нажмите «Обновить», чтобы запросить их с сервера.")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let masked = store.credentials?.maskedKey {
                    infoRow("Ключ", masked)
                } else {
                    infoRow("Источник", "Прямая ссылка на подписку")
                }

                HStack(spacing: 9) {
                    WSecondaryButton(title: "Обновить", systemImage: "arrow.clockwise") {
                        Task { await store.refreshSubscription() }
                    }
                    WSecondaryButton(title: "Пинг", systemImage: "bolt.fill") {
                        Task { await store.pingAll() }
                    }
                }
                .disabled(store.isBusy)

                WSecondaryButton(title: "Ввести ключ или ссылку", systemImage: "key.fill", action: onActivate)
            } else {
                Text("Подписка не настроена. Введите ключ активации WGL-XXXXX-XXXXX-XXXXX-XXXXX или прямую ссылку на подписку — приложение загрузит серверы и покажет их пинги.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                WPrimaryButton(title: "Активировать подписку", systemImage: "key.fill", action: onActivate)
            }
        }
        .wCard(radius: 22, padding: 16)
    }

    private func tariffText(_ profile: SubscriptionProfile) -> String {
        if let tariff = profile.tariffName, !tariff.isEmpty {
            return tariff
        }
        return "—"
    }

    // MARK: - Соединение

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("СОЕДИНЕНИЕ", systemImage: "shield.lefthalf.filled")

            HStack(spacing: 9) {
                Circle()
                    .fill(vpn.state.isConnected ? Theme.accent : Theme.textSecondary)
                    .frame(width: 7, height: 7)
                    .shadow(color: vpn.state.isConnected ? Theme.accent.opacity(0.8) : Color.clear, radius: 6)

                Text(vpn.state.isConnected ? "Защищено" : "Не защищено")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)

                Spacer(minLength: 8)

                if let server = store.selectedServer {
                    Text(server.displayTitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }

            Text(connectionDescription)
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                tunnelNotice = TunnelNotice(
                    title: "VPN-туннель не настроен",
                    message: vpn.unconfiguredReason ?? "VPN-движок не подключён к приложению."
                )
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Что нужно для VPN?")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Theme.accentLight)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(Theme.accentSoft)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(Theme.accent.opacity(0.20), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
        .wCard(radius: 22, padding: 16)
    }

    private var connectionDescription: String {
        switch vpn.state {
        case .unconfigured(let reason):
            return reason
        case .disconnected:
            return "VPN-туннель не подключён."
        case .connecting:
            return "Устанавливаем соединение…"
        case .connected:
            return "Трафик защищён VPN-туннелем."
        case .disconnecting:
            return "Отключаем VPN-туннель…"
        case .failed(let message):
            return "Ошибка подключения: \(message)"
        }
    }

    // MARK: - Speedtest URL

    private var speedtestCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("SPEEDTEST", systemImage: "speedometer")

            Text("Адреса узлов замера. Пустое поле — адрес Cloudflare по умолчанию. Изменения сохраняются автоматически и применяются при следующем запуске теста.")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("URL ЗАГРУЗКИ")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .tracking(1.0)
                .foregroundStyle(Theme.textTertiary)
            urlField(
                placeholder: SpeedtestConfiguration.defaultDownloadURLString,
                text: $speedtestDownloadURL
            )

            Text("URL ОТДАЧИ")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .tracking(1.0)
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 2)
            urlField(
                placeholder: SpeedtestConfiguration.defaultUploadURLString,
                text: $speedtestUploadURL
            )

            WSecondaryButton(title: "Сбросить URL", systemImage: "arrow.counterclockwise") {
                speedtestDownloadURL = ""
                speedtestUploadURL = ""
            }
            .disabled(speedtestDownloadURL.isEmpty && speedtestUploadURL.isEmpty)
            .padding(.top, 2)
        }
        .wCard(radius: 22, padding: 16)
    }

    private func urlField(placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .textFieldStyle(.plain)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.text)
            .tint(Theme.accent)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            .keyboardType(.URL)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(minHeight: 42)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Theme.input)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
    }

    // MARK: - О приложении

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("О ПРИЛОЖЕНИИ", systemImage: "info.circle")

            HStack {
                Text("Wengallbi PN")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text("Версия \(appVersion)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.textSecondary)
            }

            Text("Исходный код iOS-клиента. Подписка, список серверов, пинг, выбор сервера и Speedtest работают без VPN-движка. Реальный туннель требует PacketTunnel (NetworkExtension) и Xray/libXray — см. README.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .wCard(radius: 22, padding: 16)
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    // MARK: - Сброс

    private var resetButton: some View {
        Button(role: .destructive) {
            showResetConfirmation = true
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .semibold))
                Text("Сбросить подписку и данные")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(Theme.accentLight)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 46)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.22), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isResetDisabled)
        .opacity(isResetDisabled ? 0.45 : 1)
    }

    private var isResetDisabled: Bool {
        store.isBusy || (!store.hasSubscription && store.servers.isEmpty)
    }

    // MARK: - Ссылки

    private var linksCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("ССЫЛКИ", systemImage: "link")

            HStack(spacing: 9) {
                Link(destination: Self.siteURL) {
                    linkLabel(systemImage: "globe", title: "wengallbi.pro")
                }
                .accessibilityLabel("Сайт wengallbi.pro")

                Link(destination: Self.telegramURL) {
                    linkLabel(systemImage: "paperplane.fill", title: "@wengallbipn")
                }
                .accessibilityLabel("Telegram @wengallbipn")
            }
        }
        .wCard(radius: 22, padding: 16)
    }

    private func linkLabel(systemImage: String, title: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
            Text(title)
                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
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

    private var footer: some View {
        Text("Секреты подписки хранятся в Keychain, список серверов и настройки — в UserDefaults. Выбранные тема и фон сохраняются на устройстве.")
            .font(.system(size: 10.5))
            .foregroundStyle(Theme.textTertiary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }

    // MARK: - Помощники

    private func sectionTitle(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.accent)
            Text(title)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.trailing)
        }
    }
}
