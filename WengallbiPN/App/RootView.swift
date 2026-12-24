import SwiftUI

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case home
    case servers
    case speedtest
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Главная"
        case .servers: return "Серверы"
        case .speedtest: return "Speedtest"
        case .profile: return "Профиль"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .servers: return "server.rack"
        case .speedtest: return "speedometer"
        case .profile: return "person"
        }
    }

    var selectedIcon: String {
        switch self {
        case .home: return "house.fill"
        case .servers: return "server.rack"
        case .speedtest: return "speedometer"
        case .profile: return "person.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var appearance: AppearanceStore

    @State private var selectedTab: AppTab = .home
    @State private var showActivation = false

    var body: some View {
        ZStack {
            WBackground()

            VStack(spacing: 0) {
                Group {
                    switch selectedTab {
                    case .home:
                        HomeView(
                            onOpenServers: { selectedTab = .servers },
                            onOpenProfile: { selectedTab = .profile },
                            onActivate: { showActivation = true }
                        )
                    case .servers:
                        ServersView(onActivate: { showActivation = true })
                    case .speedtest:
                        SpeedtestView()
                    case .profile:
                        ProfileView(onActivate: { showActivation = true })
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                WTabBar(selection: $selectedTab)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 4)
            }
        }
        .tint(Theme.accent)
        .sheet(isPresented: $showActivation) {
            ActivationSheet()
                .environmentObject(store)
                .environmentObject(appearance)
        }
        .alert(item: $store.alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("Понятно"))
            )
        }
    }
}
