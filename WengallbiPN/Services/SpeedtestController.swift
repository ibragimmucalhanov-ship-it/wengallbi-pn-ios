import Foundation
import SwiftUI

/// Состояние и запуск Speedtest. Живёт на уровне приложения, поэтому замер
/// продолжается при переключении вкладок. Все обновления UI — на MainActor.
@MainActor
final class SpeedtestController: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var stage: SpeedtestStage = .idle
    @Published private(set) var percent: Double = 0
    @Published private(set) var currentMbps: Double = 0
    @Published private(set) var pingMs: Double?
    @Published private(set) var downloadMbps: Double?
    @Published private(set) var uploadMbps: Double?
    @Published private(set) var errorMessage: String?
    @Published private(set) var message: String = "Нажмите кнопку, чтобы измерить скорость."
    @Published private(set) var stopped = false

    private var engine: SpeedtestEngine?
    private var task: Task<Void, Never>?
    private var runID = UUID()
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hasResult: Bool {
        pingMs != nil || downloadMbps != nil || uploadMbps != nil
    }

    var stageTitle: String {
        if isRunning {
            switch stage {
            case .ping: return "Проверка задержки"
            case .download: return "Измеряем загрузку"
            case .upload: return "Измеряем отдачу"
            default: return "Идёт замер…"
            }
        }
        if stage == .failed { return "Ошибка замера" }
        if stage == .done { return "Замер завершён" }
        if stopped { return "Замер остановлен" }
        return "Готов к запуску"
    }

    func toggle() {
        if isRunning {
            stop()
        } else {
            start()
        }
    }

    func start() {
        guard !isRunning else { return }

        let configuration: SpeedtestConfiguration
        do {
            configuration = try SpeedtestConfiguration.load(defaults: defaults)
        } catch {
            runID = UUID()
            isRunning = false
            stage = .failed
            stopped = false
            percent = 0
            currentMbps = 0
            pingMs = nil
            downloadMbps = nil
            uploadMbps = nil
            errorMessage = error.localizedDescription
            message = "Не удалось выполнить замер: \(error.localizedDescription)"
            return
        }

        let id = UUID()
        runID = id
        isRunning = true
        stopped = false
        stage = .ping
        percent = 2
        currentMbps = 0
        pingMs = nil
        downloadMbps = nil
        uploadMbps = nil
        errorMessage = nil
        message = "Идёт замер скорости. Не закрывайте приложение."

        let engine = SpeedtestEngine(configuration: configuration)
        self.engine = engine

        let progressHandler: (SpeedtestProgress) -> Void = { [weak self] progress in
            Task { @MainActor [weak self] in
                self?.applyProgress(progress, runID: id)
            }
        }

        task = Task { @MainActor [weak self, engine] in
            do {
                let result = try await engine.run(progress: progressHandler)
                self?.finish(result: result, runID: id)
            } catch is CancellationError {
                self?.finishCancelled(runID: id)
            } catch {
                self?.finish(error: error, runID: id)
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        runID = UUID()
        engine?.cancel()
        task?.cancel()
        task = nil
        engine = nil
        isRunning = false
        stage = .idle
        stopped = true
        currentMbps = 0
        errorMessage = nil
        message = "Замер остановлен. Можно запустить заново."
    }

    // MARK: - Обновления с главного потока

    private func applyProgress(_ progress: SpeedtestProgress, runID id: UUID) {
        guard isRunning, runID == id else { return }
        stage = progress.stage
        percent = progress.percent
        currentMbps = progress.currentMbps
        if let ping = progress.pingMs {
            pingMs = ping
        }
        if let download = progress.downloadMbps {
            downloadMbps = download
        }
        if let upload = progress.uploadMbps {
            uploadMbps = upload
        }
    }

    private func finish(result: SpeedtestResult, runID id: UUID) {
        guard isRunning, runID == id else { return }
        pingMs = result.pingMs
        downloadMbps = result.downloadMbps
        uploadMbps = result.uploadMbps
        currentMbps = result.downloadMbps
        stage = .done
        percent = 100
        errorMessage = nil
        stopped = false
        isRunning = false
        message = "Готово. Результаты показаны выше."
        engine = nil
        task = nil
    }

    private func finishCancelled(runID id: UUID) {
        guard isRunning, runID == id else { return }
        isRunning = false
        stage = .idle
        stopped = true
        errorMessage = nil
        currentMbps = 0
        message = "Замер остановлен. Можно запустить заново."
        engine = nil
        task = nil
    }

    private func finish(error: Error, runID id: UUID) {
        guard isRunning, runID == id else { return }
        isRunning = false
        stage = .failed
        stopped = false
        errorMessage = error.localizedDescription
        message = "Не удалось выполнить замер: \(error.localizedDescription)"
        currentMbps = 0
        engine = nil
        task = nil
    }
}
