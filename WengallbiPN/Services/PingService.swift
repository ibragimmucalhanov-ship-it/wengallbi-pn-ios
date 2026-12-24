import Foundation
import Network

struct PingOutcome: Identifiable, Equatable, Sendable {
    let serverID: String
    let pingMs: Int?

    var id: String { serverID }
}

/// Измерение TCP-задержки до серверов через Network framework.
/// Это время установления TCP-соединения до host:port, а не ICMP-пинг и не
/// задержка внутри VPN-туннеля.
enum PingService {
    /// Проверяет один сервер. Возвращает миллисекунды или nil при ошибке/таймауте.
    static func ping(host: String, port: Int, timeout: TimeInterval = 2.5) async -> Int? {
        guard port > 0, port <= 65535,
              let networkPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
            return nil
        }
        let trimmedHost = host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedHost.isEmpty else { return nil }

        let connection = NWConnection(host: NWEndpoint.Host(trimmedHost), port: networkPort, using: .tcp)
        let queue = DispatchQueue(label: "pro.wengallbi.pn.ping", qos: .utility)
        let startedAt = DispatchTime.now()

        return await withCheckedContinuation { continuation in
            let probe = PingProbe(
                connection: connection,
                continuation: continuation,
                startedAt: startedAt,
                timeout: timeout
            )
            probe.start(queue: queue)
        }
    }

    /// Проверяет все серверы, ограничивая число одновременных соединений.
    static func measureAll(
        servers: [VPNServer],
        maxConcurrent: Int = 8,
        timeout: TimeInterval = 2.5
    ) async -> [PingOutcome] {
        guard !servers.isEmpty else { return [] }
        let limit = max(1, min(maxConcurrent, servers.count))
        var iterator = servers.makeIterator()
        var outcomes: [PingOutcome] = []

        await withTaskGroup(of: (String, Int?).self) { group in
            for _ in 0..<limit {
                guard let server = iterator.next() else { break }
                group.addTask {
                    (server.id, await ping(host: server.host, port: server.port, timeout: timeout))
                }
            }
            for await result in group {
                outcomes.append(PingOutcome(serverID: result.0, pingMs: result.1))
                if let server = iterator.next() {
                    group.addTask {
                        (server.id, await ping(host: server.host, port: server.port, timeout: timeout))
                    }
                }
            }
        }

        return outcomes
    }
}

/// Обёртка над NWConnection: ждёт состояние .ready, .failed или таймаут и
/// гарантированно возобновляет continuation один раз.
private final class PingProbe {
    private let connection: NWConnection
    private let continuation: CheckedContinuation<Int?, Never>
    private let startedAt: DispatchTime
    private let timeout: TimeInterval
    private let lock = NSLock()
    private var finished = false
    private var timeoutWorkItem: DispatchWorkItem?

    init(
        connection: NWConnection,
        continuation: CheckedContinuation<Int?, Never>,
        startedAt: DispatchTime,
        timeout: TimeInterval
    ) {
        self.connection = connection
        self.continuation = continuation
        self.startedAt = startedAt
        self.timeout = timeout
    }

    func start(queue: DispatchQueue) {
        // Сильные ссылки на self намеренно удерживают probe до завершения:
        // состояние .ready, ошибка или таймаут снимают обработчики и разрывают цикл.
        connection.stateUpdateHandler = { [self] state in
            switch state {
            case .ready:
                let elapsed = DispatchTime.now().uptimeNanoseconds &- startedAt.uptimeNanoseconds
                let milliseconds = Int(elapsed / 1_000_000)
                finish(latency: max(1, milliseconds))
            case .failed, .cancelled, .waiting:
                finish(latency: nil)
            default:
                break
            }
        }

        let workItem = DispatchWorkItem { [self] in
            finish(latency: nil)
        }
        timeoutWorkItem = workItem
        queue.asyncAfter(deadline: .now() + timeout, execute: workItem)
        connection.start(queue: queue)
    }

    private func finish(latency: Int?) {
        lock.lock()
        if finished {
            lock.unlock()
            return
        }
        finished = true
        lock.unlock()

        timeoutWorkItem?.cancel()
        timeoutWorkItem = nil
        connection.stateUpdateHandler = nil
        connection.cancel()
        continuation.resume(returning: latency)
    }
}
