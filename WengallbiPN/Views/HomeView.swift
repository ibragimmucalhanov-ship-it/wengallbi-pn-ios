import SwiftUI
import Foundation

struct HomeView: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var vpn: VPNController
    @EnvironmentObject private var appearance: AppearanceStore

    let onOpenServers: () -> Void
    let onOpenProfile: () -> Void
    let onActivate: () -> Void

    @State private var tunnelNotice: TunnelNotice?

    var body: some View {
        NavigationStack {
            ZStack {
                WBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        header
                        hero
                        selectedServerCard
                            .padding(.top, 8)
                        statsRow
                        nearbySection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 18)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: VPNServer.self) { server in
                ServerDetailView(serverID: server.id)
            }
        }
        .sheet(item: $tunnelNotice) { notice in
            TunnelInfoSheet(title: notice.title, message: notice.message)
                .environmentObject(appearance)
        }
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(spacing: 11) {
            Image("Logo")
                .resizable()
                .scaledToFill()
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.borderStrong, lineWidth: 1)
                )
                .shadow(color: Theme.accent.opacity(0.22), radius: 14)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text("Wengallbi")
                        .foregroundStyle(Theme.text)
                    Text("PN")
                        .foregroundStyle(Theme.accent)
                }
                .font(.system(size: 19, weight: .bold, design: .rounded))

                Text("ЧАСТНАЯ СЕТЬ")
                    .font(.system(size: 8, weight: .semibold, design: .rounded))
                    .tracking(2.0)
                    .foregroundStyle(Theme.textTertiary)
            }

            Spacer(minLength: 8)

            WIconButton(systemImage: "slider.horizontal.3", action: onOpenProfile)
                .accessibilityLabel("Настройки")
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Герой: статус, кнопка питания, таймер

    private var hero: some View {
        VStack(spacing: 0) {
            StatusPill(
                title: vpn.state.isConnected ? "ЗАЩИЩЕНО" : "НЕ ЗАЩИЩЕНО",
                isProtected: vpn.state.isConnected
            )
            .padding(.top, 12)

            PowerOrb(
                isConnected: vpn.state.isConnected,
                isBusy: vpn.state.isBusy
            ) {
                Task { await handlePowerTap() }
            }
            .padding(.top, 2)

            Text(stateLine)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(vpn.state.isConnected ? Theme.accentLight : Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, 2)

            timerView
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var timerView: some View {
        if case .connected(let since) = vpn.state {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(timerText(since: since, at: context.date))
                    .font(.system(size: 38, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.text)
                    .contentTransition(.numericText())
            }
        } else {
            Text("00:00:00")
                .font(.system(size: 38, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.text)
        }
    }

    private var stateLine: String {
        switch vpn.state {
        case .connected:
            return "Соединение защищено"
        case .connecting:
            return "Подключение…"
        case .disconnecting:
            return "Отключение…"
        case .disconnected:
            return "Соединение не защищено"
        case .unconfigured:
            return "VPN-туннель не настроен"
        case .failed:
            return "Ошибка подключения"
        }
    }

    private func timerText(since: Date, at date: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(since)))
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remaining = seconds % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, remaining)
    }

    @MainActor
    private func handlePowerTap() async {
        do {
            if vpn.state.isConnected {
                await vpn.disconnect()
            } else {
                try await vpn.connect(server: store.selectedServer)
            }
        } catch let error as WengallbiError {
            switch error {
            case .tunnelNotConfigured(let reason):
                tunnelNotice = TunnelNotice(title: "VPN-туннель не настроен", message: reason)
            case .noServerSelected:
                tunnelNotice = TunnelNotice(
                    title: "Сервер не выбран",
                    message: "Сначала выберите сервер в разделе «Серверы» или активируйте подписку."
                )
            default:
                tunnelNotice = TunnelNotice(
                    title: "Не удалось подключиться",
                    message: error.errorDescription ?? "Неизвестная ошибка."
                )
            }
        } catch {
            tunnelNotice = TunnelNotice(
                title: "Не удалось подключиться",
                message: error.localizedDescription
            )
        }
    }

    // MARK: - Карточка выбранного сервера

    @ViewBuilder
    private var selectedServerCard: some View {
        if let server = store.selectedServer {
            NavigationLink(value: server) {
                HStack(spacing: 11) {
                    FlagBadge(location: server.location, size: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(server.displayTitle)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.text)
                            .lineLimit(1)
                        Text(server.detailsLine)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    PingText(pingMs: server.pingMs, fontSize: 13)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.textTertiary)
                }
                .padding(.horizontal, 14)
                .frame(height: 64)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Theme.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(server.displayTitle), \(server.detailsLine)")
        } else {
            Button(action: store.hasSubscription ? onOpenServers : onActivate) {
                HStack(spacing: 11) {
                    ZStack {
                        Circle()
                            .fill(Theme.cardDark)
                            .frame(width: 38, height: 38)
                        Image(systemName: "globe")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Сервер не выбран")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.text)
                        Text(store.hasSubscription ? "Выберите сервер из списка" : "Активируйте подписку, чтобы загрузить серверы")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.textTertiary)
                }
                .padding(.horizontal, 14)
                .frame(height: 64)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Theme.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Плитки статистики

    private var statsRow: some View {
        HStack(spacing: 9) {
            StatTile(title: "ЗАГРУЗКА", systemImage: "arrow.down", value: "—", unit: "Мбит/с")
            StatTile(title: "ОТДАЧА", systemImage: "arrow.up", value: "—", unit: "Мбит/с")
            StatTile(
                title: "ПИНГ",
                systemImage: "bolt.fill",
                value: selectedPingText,
                unit: "мс"
            )
        }
        .padding(.top, 12)
    }

    private var selectedPingText: String {
        if let ping = store.selectedServer?.pingMs {
            return String(ping)
        }
        return "—"
    }

    // MARK: - Серверы рядом

    private var nearbySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            ServersBlockHeader(
                title: "Серверы рядом",
                showsAll: true,
                onShowAll: onOpenServers
            )

            if store.nearbyServers.isEmpty {
                emptyServersCard
            } else {
                HStack(alignment: .top, spacing: 11) {
                    ForEach(store.nearbyServers) { server in
                        NearbyServerCard(
                            server: server,
                            isSelected: server.id == store.selectedServerID
                        ) {
                            store.select(serverID: server.id)
                        }
                    }
                    if store.nearbyServers.count == 1 {
                        Color.clear
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.top, 16)
    }

    private var emptyServersCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Theme.accentSoft)
                        .frame(width: 34, height: 34)
                    Image(systemName: "key.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Серверы ещё не загружены")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.text)
                    Text("Введите ключ активации или ссылку на подписку.")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textSecondary)
                }

                Spacer(minLength: 0)
            }

            Button(action: onActivate) {
                HStack(spacing: 6) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Активировать подписку")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Theme.accentLight)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.accentSoft)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.accent.opacity(0.25), lineWidth: 1)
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
}

// MARK: - Кнопка питания

private struct PowerOrb: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let isConnected: Bool
    let isBusy: Bool
    let action: () -> Void

    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .strokeBorder(Theme.accent.opacity(isConnected ? 0.20 : 0.10), lineWidth: 1)
                    .frame(width: 230, height: 230)

                Circle()
                    .strokeBorder(Theme.border, lineWidth: 1)
                    .frame(width: 212, height: 212)

                Circle()
                    .trim(from: 0.04, to: 0.30)
                    .stroke(
                        Theme.accent.opacity(isConnected ? 0.95 : 0.55),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-120))
                    .frame(width: 216, height: 216)
                    .shadow(color: Theme.accent.opacity(0.65), radius: 6)

                Circle()
                    .fill(Theme.accent.opacity(isConnected ? 0.22 : 0.13))
                    .frame(width: 170, height: 170)
                    .blur(radius: 30)
                    .scaleEffect(pulse ? 1.08 : 0.94)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Theme.accentDeep,
                                Theme.cardDark,
                                Theme.background
                            ],
                            center: UnitPoint(x: 0.35, y: 0.24),
                            startRadius: 4,
                            endRadius: 140
                        )
                    )
                    .frame(width: 186, height: 186)
                    .overlay(
                        Circle()
                            .strokeBorder(Theme.borderStrong, lineWidth: 1)
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(Theme.accent.opacity(0.42), lineWidth: 1)
                    )
                    .shadow(color: Theme.accent.opacity(isConnected ? 0.36 : 0.20), radius: 32, x: 0, y: 10)
                    .shadow(color: Color.black.opacity(0.55), radius: 24, x: 0, y: 18)

                Image(systemName: "power")
                    .font(.system(size: 46, weight: .light))
                    .foregroundStyle(Color.white)
                    .shadow(color: Theme.accent.opacity(0.55), radius: 14)
            }
            .frame(width: 238, height: 238)
            .contentShape(Circle())
            .opacity(isBusy ? 0.7 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(powerAccessibilityLabel)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var powerAccessibilityLabel: String {
        isConnected ? "Отключить VPN" : "Подключить VPN"
    }
}

// MARK: - Плитка статистики

private struct StatTile: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let title: String
    let systemImage: String
    let value: String
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 8, weight: .bold))
                Text(title)
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .tracking(1.0)
            }
            .foregroundStyle(Theme.textTertiary)
            .lineLimit(1)

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.text)
                Text(unit)
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, minHeight: 78, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }
}
