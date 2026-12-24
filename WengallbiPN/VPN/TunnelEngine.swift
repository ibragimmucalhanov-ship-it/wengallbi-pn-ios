import Foundation

/// Состояние VPN-туннеля. В этой сборке движок не сконфигурирован, поэтому
/// состояние честно остаётся `.unconfigured` и никогда не становится `.connected`.
enum TunnelState: Equatable {
    case unconfigured(reason: String)
    case disconnected
    case connecting
    case connected(since: Date)
    case disconnecting
    case failed(String)

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }

    var isBusy: Bool {
        switch self {
        case .connecting, .disconnecting:
            return true
        default:
            return false
        }
    }
}

/// Абстракция VPN-движка. Реализация для iOS должна работать через
/// NetworkExtension (NETunnelProviderManager + PacketTunnelProvider) и Xray,
/// но сам движок в этот исходный код не входит.
@MainActor
protocol TunnelEngine: AnyObject {
    var isConfigured: Bool { get }
    var unconfiguredReason: String { get }
    func connect(to server: VPNServer) async throws
    func disconnect() async
}

/// Заглушка-движок, которая честно сообщает, что туннель не сконфигурирован.
/// Кнопка питания вызывает connect(to:) и получает понятную ошибку.
@MainActor
final class UnconfiguredTunnelEngine: TunnelEngine {
    let isConfigured = false
    let unconfiguredReason: String

    init(reason: String = "В этой сборке нет VPN-движка: не добавлены PacketTunnel (NetworkExtension) и Xray/libXray. Приложение может загружать подписку, показывать серверы и измерять пинг, но не может защитить трафик.") {
        self.unconfiguredReason = reason
    }

    func connect(to server: VPNServer) async throws {
        throw WengallbiError.tunnelNotConfigured(unconfiguredReason)
    }

    func disconnect() async {}
}
