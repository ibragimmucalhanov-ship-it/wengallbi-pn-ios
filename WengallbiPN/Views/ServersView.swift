import SwiftUI

struct ServersView: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var appearance: AppearanceStore
    let onActivate: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                WBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ServersBlockHeader(
                            title: "Серверы",
                            subtitle: "Серверов: \(store.servers.count)"
                        )
                        .padding(.top, 4)

                        SubscriptionSummaryCard(onActivate: onActivate)
                            .padding(.top, 14)

                        if store.servers.isEmpty {
                            emptyState
                        } else {
                            LazyVStack(spacing: 9) {
                                ForEach(store.servers) { server in
                                    ServerRow(server: server)
                                }
                            }
                            .padding(.top, 14)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 18)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: VPNServer.self) { server in
                ServerDetailView(serverID: server.id)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.accentSoft)
                    .frame(width: 58, height: 58)
                Image(systemName: "globe")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Theme.accentLight)
            }

            Text("Список серверов пуст")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.text)

            Text("Активируйте подписку по ключу WGL-… или вставьте прямую ссылку — серверы появятся здесь. Прямая ссылка тоже считается полноценной подпиской. Если подписка уже добавлена, нажмите «Обновить подписку» в окне справа сверху.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            WSecondaryButton(title: "Ввести ключ или ссылку", systemImage: "key.fill", action: onActivate)
                .frame(maxWidth: 260)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
        .padding(.top, 14)
    }
}
