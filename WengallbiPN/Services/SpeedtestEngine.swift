import Foundation

enum SpeedtestStage: String, Equatable, Sendable {
    case idle
    case ping
    case download
    case upload
    case done
    case failed
}

struct SpeedtestProgress: Equatable, Sendable {
    var stage: SpeedtestStage
    var percent: Double
    var currentMbps: Double
    var pingMs: Double?
    var downloadMbps: Double?
    var uploadMbps: Double?
}

struct SpeedtestResult: Equatable, Sendable {
    var pingMs: Double
    var downloadMbps: Double
    var uploadMbps: Double
}

enum SpeedtestError: LocalizedError, Equatable, Sendable {
    case invalidDownloadURL
    case invalidUploadURL
    case httpStatus(Int)
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .invalidDownloadURL:
            return "Некорректный URL загрузки в настройках Speedtest. Нужен адрес http(s)://…"
        case .invalidUploadURL:
            return "Некорректный URL отдачи в настройках Speedtest. Нужен адрес http(s)://…"
        case .httpStatus(let code):
            return "Сервер замера ответил HTTP \(code)."
        case .failed(let message):
            return message
        }
    }
}

/// Настройки Speedtest. URL можно переопределить в «Профиле»; ключи
/// UserDefaults: speedtest_download_url и speedtest_upload_url.
struct SpeedtestConfiguration: Equatable, Sendable {
    var downloadURL: URL
    var uploadURL: URL
    var pingURL: URL
    var downloadStreams: Int = 4
    var uploadStreams: Int = 3
    var downloadDuration: TimeInterval = 6
    var uploadDuration: TimeInterval = 5
    var pingRequests: Int = 4

    static let defaultDownloadURLString = "https://speed.cloudflare.com/__down?bytes=25000000"
    static let defaultUploadURLString = "https://speed.cloudflare.com/__up"
    static let defaultPingURLString = "https://speed.cloudflare.com/__down?bytes=0"

    static func load(defaults: UserDefaults = .standard) throws -> SpeedtestConfiguration {
        let customDownload = nonEmpty(defaults.string(forKey: "speedtest_download_url"))
        let customUpload = nonEmpty(defaults.string(forKey: "speedtest_upload_url"))
        let downloadString = customDownload ?? defaultDownloadURLString
        let uploadString = customUpload ?? defaultUploadURLString
        let pingString = customDownload ?? defaultPingURLString

        guard let downloadURL = validURL(downloadString) else {
            throw SpeedtestError.invalidDownloadURL
        }
        guard let uploadURL = validURL(uploadString) else {
            throw SpeedtestError.invalidUploadURL
        }
        guard let pingURL = validURL(pingString) else {
            throw SpeedtestError.invalidDownloadURL
        }
        return SpeedtestConfiguration(downloadURL: downloadURL, uploadURL: uploadURL, pingURL: pingURL)
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func validURL(_ string: String) -> URL? {
        guard let url = URL(string: string),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            return nil
        }
        return url
    }
}

/// Собственный движок замера скорости Wengallbi на URLSession:
/// пинг (4 запроса, среднее по 3 после прогрева), загрузка (4 потока, ~6 с),
/// отдача (3 потока POST, ~5 с). Полностью отменяемый.
final class SpeedtestEngine {
    private let configuration: SpeedtestConfiguration
    private let lock = NSLock()
    private var cancelled = false
    private var activeTransfer: SpeedtestTransfer?
    private var progressHandler: ((SpeedtestProgress) -> Void)?

    init(configuration: SpeedtestConfiguration) {
        self.configuration = configuration
    }

    func cancel() {
        lock.lock()
        cancelled = true
        let transfer = activeTransfer
        lock.unlock()
        transfer?.cancel()
    }

    func run(progress: @escaping (SpeedtestProgress) -> Void) async throws -> SpeedtestResult {
        progressHandler = progress
        if isCancelled { throw CancellationError() }
        try Task.checkCancellation()

        report(stage: .ping, percent: 2, currentMbps: 0, pingMs: nil, downloadMbps: nil, uploadMbps: nil)
        let ping = try await measurePing()

        try checkCancelled()
        report(stage: .download, percent: 10, currentMbps: 0, pingMs: ping, downloadMbps: 0, uploadMbps: nil)
        let download = try await measureTransfer(
            kind: .download,
            url: configuration.downloadURL,
            streams: configuration.downloadStreams,
            duration: configuration.downloadDuration,
            percentRange: 10...55,
            pingMs: ping,
            completedDownloadMbps: nil
        )

        try checkCancelled()
        report(stage: .upload, percent: 56, currentMbps: 0, pingMs: ping, downloadMbps: download, uploadMbps: 0)
        let upload = try await measureTransfer(
            kind: .upload,
            url: configuration.uploadURL,
            streams: configuration.uploadStreams,
            duration: configuration.uploadDuration,
            percentRange: 56...99,
            pingMs: ping,
            completedDownloadMbps: download
        )

        try checkCancelled()
        report(
            stage: .done,
            percent: 100,
            currentMbps: download,
            pingMs: ping,
            downloadMbps: download,
            uploadMbps: upload
        )
        return SpeedtestResult(pingMs: ping, downloadMbps: download, uploadMbps: upload)
    }

    private var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }

    private func checkCancelled() throws {
        if isCancelled { throw CancellationError() }
        try Task.checkCancellation()
    }

    private func report(
        stage: SpeedtestStage,
        percent: Double,
        currentMbps: Double,
        pingMs: Double?,
        downloadMbps: Double?,
        uploadMbps: Double?
    ) {
        let update = SpeedtestProgress(
            stage: stage,
            percent: percent,
            currentMbps: currentMbps,
            pingMs: pingMs,
            downloadMbps: downloadMbps,
            uploadMbps: uploadMbps
        )
        progressHandler?(update)
    }

    private func setActiveTransfer(_ transfer: SpeedtestTransfer) {
        lock.lock()
        activeTransfer = transfer
        let shouldCancel = cancelled
        lock.unlock()
        if shouldCancel {
            transfer.cancel()
        }
    }

    private func clearActiveTransfer() {
        lock.lock()
        activeTransfer = nil
        lock.unlock()
    }

    private func measureTransfer(
        kind: SpeedtestTransfer.Kind,
        url: URL,
        streams: Int,
        duration: TimeInterval,
        percentRange: ClosedRange<Double>,
        pingMs: Double,
        completedDownloadMbps: Double?
    ) async throws -> Double {
        try checkCancelled()
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Double, Error>) in
            let transfer = SpeedtestTransfer(
                kind: kind,
                url: url,
                streams: streams,
                duration: duration,
                onSpeed: { [weak self] speed, fraction in
                    guard let self else { return }
                    let clamped = max(0, min(1, fraction))
                    let percent = percentRange.lowerBound
                        + (percentRange.upperBound - percentRange.lowerBound) * clamped
                    self.report(
                        stage: kind == .download ? .download : .upload,
                        percent: percent,
                        currentMbps: speed,
                        pingMs: pingMs,
                        downloadMbps: kind == .download ? speed : completedDownloadMbps,
                        uploadMbps: kind == .upload ? speed : nil
                    )
                },
                completion: { [weak self] result in
                    self?.clearActiveTransfer()
                    continuation.resume(with: result)
                }
            )
            setActiveTransfer(transfer)
            transfer.start()
        }
    }

    private func measurePing() async throws -> Double {
        let sessionConfiguration = URLSessionConfiguration.ephemeral
        sessionConfiguration.timeoutIntervalForRequest = 8
        sessionConfiguration.timeoutIntervalForResource = 12
        sessionConfiguration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        sessionConfiguration.urlCache = nil
        sessionConfiguration.httpCookieStorage = nil
        let session = URLSession(configuration: sessionConfiguration)
        defer { session.invalidateAndCancel() }

        let requests = max(2, configuration.pingRequests)
        var samples: [Double] = []

        for index in 0..<requests {
            try checkCancelled()
            var request = URLRequest(url: configuration.pingURL)
            request.httpMethod = "GET"
            request.timeoutInterval = 8
            request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            request.setValue("bytes=0-0", forHTTPHeaderField: "Range")
            request.setValue("*/*", forHTTPHeaderField: "Accept")
            request.setValue("WengallbiPN-Speedtest/1.0", forHTTPHeaderField: "User-Agent")

            let started = DispatchTime.now()
            do {
                let (stream, response) = try await session.bytes(for: request)
                _ = stream
                let elapsedNanoseconds = DispatchTime.now().uptimeNanoseconds - started.uptimeNanoseconds
                let elapsedMs = Double(elapsedNanoseconds) / 1_000_000.0
                guard let http = response as? HTTPURLResponse else {
                    throw SpeedtestError.failed("Сервер замера вернул неожиданный ответ.")
                }
                guard (200...299).contains(http.statusCode) else {
                    throw SpeedtestError.httpStatus(http.statusCode)
                }
                if index > 0 {
                    samples.append(elapsedMs)
                }
                let percent = 2.0 + 8.0 * Double(index + 1) / Double(requests)
                report(
                    stage: .ping,
                    percent: percent,
                    currentMbps: 0,
                    pingMs: samples.last,
                    downloadMbps: nil,
                    uploadMbps: nil
                )
            } catch {
                if Task.isCancelled { throw CancellationError() }
                if let speedError = error as? SpeedtestError { throw speedError }
                if error is CancellationError { throw error }
                throw SpeedtestError.failed("Проверка задержки не удалась: \(NetworkErrorText.message(for: error))")
            }
        }

        guard !samples.isEmpty else {
            throw SpeedtestError.failed("Проверка задержки не дала результатов.")
        }
        return samples.reduce(0, +) / Double(samples.count)
    }
}

/// Один этап замера (загрузка или отдача): несколько параллельных потоков,
/// подсчёт байт через URLSessionDelegate, остановка по таймеру.
private final class SpeedtestTransfer: NSObject {
    enum Kind: Equatable {
        case download
        case upload
    }

    private let kind: Kind
    private let url: URL
    private let streams: Int
    private let duration: TimeInterval
    private let onSpeed: (Double, Double) -> Void
    private let completion: (Result<Double, Error>) -> Void

    private let stateQueue: DispatchQueue
    private let delegateQueue: OperationQueue
    private let cancelLock = NSLock()
    private var cancelRequested = false

    private var session: URLSession?
    private var timer: DispatchSourceTimer?
    private var tasks: [Int: URLSessionTask] = [:]
    private var taskErrors: [Int: Error] = [:]
    private var activeTasks = 0
    private var bytes: Int64 = 0
    private var startedAt: Date?
    private var stopped = false
    private var finished = false
    private var lastError: Error?
    private var uploadBody = Data()

    init(
        kind: Kind,
        url: URL,
        streams: Int,
        duration: TimeInterval,
        onSpeed: @escaping (Double, Double) -> Void,
        completion: @escaping (Result<Double, Error>) -> Void
    ) {
        self.kind = kind
        self.url = url
        self.streams = max(1, streams)
        self.duration = max(0.5, duration)
        self.onSpeed = onSpeed
        self.completion = completion

        let queue = DispatchQueue(label: "pro.wengallbi.pn.speedtest.transfer", qos: .utility)
        self.stateQueue = queue
        let operationQueue = OperationQueue()
        operationQueue.underlyingQueue = queue
        operationQueue.maxConcurrentOperationCount = 1
        self.delegateQueue = operationQueue
        if kind == .upload {
            self.uploadBody = Data(count: 4 * 1024 * 1024)
        }
        super.init()
    }

    func start() {
        stateQueue.async { [weak self] in
            guard let self else { return }
            if self.isCancelRequested {
                self.finish(cancelled: true, naturalEnd: false)
            } else {
                self.begin()
            }
        }
    }

    func cancel() {
        cancelLock.lock()
        cancelRequested = true
        cancelLock.unlock()
        stateQueue.async { [weak self] in
            self?.finish(cancelled: true, naturalEnd: false)
        }
    }

    private var isCancelRequested: Bool {
        cancelLock.lock()
        defer { cancelLock.unlock() }
        return cancelRequested
    }

    private func begin() {
        guard !finished else { return }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 30
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        session = URLSession(configuration: configuration, delegate: self, delegateQueue: delegateQueue)
        startedAt = Date()

        for _ in 0..<streams {
            startTask()
        }

        let source = DispatchSource.makeTimerSource(queue: stateQueue)
        source.schedule(deadline: .now() + 0.2, repeating: 0.2)
        source.setEventHandler { [weak self] in
            self?.tick()
        }
        timer = source
        source.resume()
    }

    private func makeRequest() -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = kind == .upload ? "POST" : "GET"
        request.timeoutInterval = 15
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        request.setValue("WengallbiPN-Speedtest/1.0", forHTTPHeaderField: "User-Agent")
        if kind == .upload {
            request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        }
        return request
    }

    private func startTask() {
        guard !finished, !stopped, let session else { return }
        let request = makeRequest()
        let task: URLSessionTask
        if kind == .download {
            task = session.dataTask(with: request)
        } else {
            task = session.uploadTask(with: request, from: uploadBody)
        }
        activeTasks += 1
        tasks[task.taskIdentifier] = task
        task.resume()
    }

    private func tick() {
        guard !finished, let startedAt else { return }
        let elapsed = max(0.05, Date().timeIntervalSince(startedAt))
        let speed = Double(bytes) * 8.0 / elapsed / 1_000_000.0
        let fraction = min(1.0, max(0.0, elapsed / duration))
        onSpeed(speed, fraction)
        if elapsed >= duration {
            finish(cancelled: false, naturalEnd: false)
        }
    }

    private func finish(cancelled: Bool, naturalEnd: Bool) {
        guard !finished else { return }
        finished = true
        stopped = true

        timer?.cancel()
        timer = nil
        for task in tasks.values {
            task.cancel()
        }
        tasks.removeAll()
        session?.invalidateAndCancel()
        session = nil

        if cancelled {
            completion(.failure(CancellationError()))
            return
        }

        let elapsed = max(0.05, startedAt.map { Date().timeIntervalSince($0) } ?? 0)
        let speed = Double(bytes) * 8.0 / elapsed / 1_000_000.0
        if bytes > 0, (!naturalEnd || activeTasks > 0) {
            completion(.success(speed))
            return
        }

        let detail: String
        if let lastError {
            detail = NetworkErrorText.message(for: lastError)
        } else {
            detail = kind == .download ? "узел не вернул данные" : "узел не принял данные"
        }
        let message = kind == .download
            ? "Загрузка не удалась: \(detail)"
            : "Отдача не удалась: \(detail)"
        completion(.failure(SpeedtestError.failed(message)))
    }
}

extension SpeedtestTransfer: URLSessionDataDelegate {
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !finished, kind == .download else { return }
        bytes += Int64(data.count)
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard !finished else {
            completionHandler(.cancel)
            return
        }
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            taskErrors[dataTask.taskIdentifier] = SpeedtestError.httpStatus(http.statusCode)
            completionHandler(.cancel)
        } else {
            completionHandler(.allow)
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        guard !finished, kind == .upload else { return }
        bytes += bytesSent
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard !finished else { return }
        tasks.removeValue(forKey: task.taskIdentifier)
        activeTasks = max(0, activeTasks - 1)

        var failure = taskErrors.removeValue(forKey: task.taskIdentifier) ?? error
        if failure == nil,
           let http = task.response as? HTTPURLResponse,
           !(200...299).contains(http.statusCode) {
            failure = SpeedtestError.httpStatus(http.statusCode)
        }

        if let failure {
            lastError = failure
        } else if !stopped {
            startTask()
        }
        if activeTasks <= 0 {
            finish(cancelled: false, naturalEnd: true)
        }
    }
}
