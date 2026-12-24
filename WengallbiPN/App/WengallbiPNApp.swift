import SwiftUI

@main
@MainActor
struct WengallbiPNApp: App {
    @StateObject private var store: SubscriptionStore
    @StateObject private var vpn: VPNController
    @StateObject private var appearance: AppearanceStore
    @StateObject private var speedtest: SpeedtestController

    init() {
        _store = StateObject(wrappedValue: SubscriptionStore())
        _vpn = StateObject(wrappedValue: VPNController())
        _appearance = StateObject(wrappedValue: AppearanceStore.shared)
        _speedtest = StateObject(wrappedValue: SpeedtestController())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(vpn)
                .environmentObject(appearance)
                .environmentObject(speedtest)
                .preferredColorScheme(.dark)
        }
    }
}
