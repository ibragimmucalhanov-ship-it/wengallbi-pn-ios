import Foundation
import SwiftUI

/// Контроллер туннеля. Управляет состоянием и вызывает TunnelEngine.
/// В текущей сборке используется UnconfiguredTunnelEngine: состояние всегда
/// «не настроено», а статус в интерфейсе — «НЕ ЗАЩИЩЕНО».
@MainActor
final class VPNController: ObservableObject {
    @Published private(set) var state: TunnelState
    private let engine: TunnelEngine

    init(engine: TunnelEngine? = nil) {
        let resolvedEngine = engine ?? UnconfiguredTunnelEngine()
        self.engine = resolvedEngine
        if resolvedEngine.isConfigured {
            self.state = .disconnected
        } else {
            self.state = .unconfigured(reason: resolvedEngine.unconfiguredReason)
        }
    }

    var isConfigured: Bool {
        engine.isConfigured
    }

    var unconfiguredReason: String? {
        if case .unconfigured(let reason) = state {
            return reason
        }
        return nil
    }

    /// Кнопка питания: подключиться или отключиться.
    func toggle(server: VPNServer?) async throws {
        if state.isConnected {
            await disconnect()
        } else {
            try await connect(server: server)
        }
    }

    /// Подключение к выбранному серверу. Без настроенного движка всегда
    /// бросает ошибку и не переводит статус в «защищено».
    func connect(server: VPNServer?) async throws {
        guard engine.isConfigured else {
            let reason = engine.unconfiguredReason
            state = .unconfigured(reason: reason)
            throw WengallbiError.tunnelNotConfigured(reason)
        }

        switch state {
        case .connecting, .connected, .disconnecting:
            return
        case .disconnected, .failed, .unconfigured:
            break
        }

        guard let server else {
            throw WengallbiError.noServerSelected
        }

        state = .connecting
        do {
            try await engine.connect(to: server)
            state = .connected(since: Date())
        } catch {
            if let wengallbiError = error as? WengallbiError {
                state = .failed(wengallbiError.errorDescription ?? "Ошибка подключения.")
            } else {
                state = .failed(error.localizedDescription)
            }
            throw error
        }
    }

    /// Отключение. Для незаконфигурированного движка просто фиксирует состояние.
    func disconnect() async {
        guard engine.isConfigured else {
            state = .unconfigured(reason: engine.unconfiguredReason)
            return
        }

        switch state {
        case .connected, .connecting, .failed:
            break
        case .disconnected, .unconfigured, .disconnecting:
            state = .disconnected
            return
        }

        state = .disconnecting
        await engine.disconnect()
        state = .disconnected
    }

    /// Сброс при удалении подписки.
    func reset() async {
        if engine.isConfigured {
            await engine.disconnect()
            state = .disconnected
        } else {
            state = .unconfigured(reason: engine.unconfiguredReason)
        }
    }
}
