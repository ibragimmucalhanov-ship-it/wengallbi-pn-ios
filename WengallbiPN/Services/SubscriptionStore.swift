import Foundation
import SwiftUI

struct StoreAlert: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
}

/// Состояние подписки: ключ/ссылка, профиль, серверы, выбранный сервер и пинги.
///
/// Секреты (ключ и ссылка) лежат в Keychain, список серверов, профиль и выбор —
/// в UserDefaults. Все методы изменения состояния изолированы на MainActor.
@MainActor
final class SubscriptionStore: ObservableObject {
    private enum DefaultsKey {
        static let servers = "wengallbi.servers.v1"
        static let profile = "wengallbi.profile.v1"
        static let selectedServer = "wengallbi.selectedServer.v1"
    }

    private let defaults: UserDefaults
    private let keychain: KeychainStore

    @Published private(set) var servers: [VPNServer] = []
    @Published private(set) var selectedServerID: String?
    @Published private(set) var profile: SubscriptionProfile?
    @Published private(set) var credentials: SubscriptionCredentials?
    @Published private(set) var isRefreshing = false
    @Published private(set) var isPinging = false
    @Published var alert: StoreAlert?

    init(
        defaults: UserDefaults = .standard,
        keychain: KeychainStore = KeychainStore(
            service: "pro.wengallbi.pn.subscription",
            account: "credentials"
        )
    ) {
        self.defaults = defaults
        self.keychain = keychain
        loadState()
    }

    // MARK: - Вычисляемые свойства

    var hasSubscription: Bool {
        if !servers.isEmpty { return true }
        if let credentials {
            if !credentials.subscriptionURL.isEmpty { return true }
            if let key = credentials.activationKey, !key.isEmpty { return true }
        }
        if let profile, profile.hasPlanData { return true }
        return false
    }

    var selectedServer: VPNServer? {
        guard let selectedServerID else { return nil }
        return servers.first { $0.id == selectedServerID }
    }

    var isBusy: Bool {
        isRefreshing || isPinging
    }

    /// «Серверы рядом»: выбранный сервер и серверы с наименьшим измеренным
    /// пингом (или просто первые из списка, если пинг ещё не измерялся).
    /// Геолокация здесь не используется.
    var nearbyServers: [VPNServer] {
        guard !servers.isEmpty else { return [] }
        var result: [VPNServer] = []
        if let selected = selectedServer {
            result.append(selected)
        }
        let others = servers.enumerated()
            .filter { $0.element.id != selectedServerID }
            .sorted { lhs, rhs in
                let left = lhs.element.pingMs ?? Int.max
                let right = rhs.element.pingMs ?? Int.max
                if left != right { return left < right }
                return lhs.offset < rhs.offset
            }
            .map { $0.element }
        let remaining = max(0, 2 - result.count)
        result.append(contentsOf: others.prefix(remaining))
        return result
    }

    // MARK: - Действия пользователя

    func select(serverID: String) {
        guard servers.contains(where: { $0.id == serverID }) else { return }
        guard selectedServerID != serverID else { return }
        selectedServerID = serverID
        persistSelection()
    }

    /// «Обновить подписку»: заново скачивает и разбирает подписку.
    func refreshSubscription() async {
        guard !isBusy else { return }
        guard let urlString = credentials?.subscriptionURL, !urlString.isEmpty else {
            alert = StoreAlert(
                title: "Подписка не настроена",
                message: "Введите ключ активации WGL-XXXXX-XXXXX-XXXXX-XXXXX или ссылку на подписку, затем повторите обновление."
            )
            return
        }

        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let fetched = try await fetchSubscription(from: urlString)
            apply(servers: fetched.servers)
            await applySubscriptionMetadata(headers: fetched.headers)
            markUpdated()
        } catch {
            alert = StoreAlert(title: "Не удалось обновить подписку", message: Self.message(for: error))
        }
    }

    /// «Пинг»: проверяет TCP-задержку до всех серверов и выбирает лучший.
    func pingAll() async {
        guard !isBusy else { return }
        guard !servers.isEmpty else {
            alert = StoreAlert(
                title: "Нет серверов",
                message: "Сначала активируйте подписку и загрузите список серверов."
            )
            return
        }

        isPinging = true
        defer { isPinging = false }

        let targets = servers
        let outcomes = await PingService.measureAll(servers: targets)

        var measured: [String: Int] = [:]
        for outcome in outcomes {
            if let ping = outcome.pingMs {
                measured[outcome.serverID] = ping
            }
        }
        for index in servers.indices {
            servers[index].pingMs = measured[servers[index].id]
        }

        // Лучший по пингу становится выбранным.
        if let best = servers
            .filter({ $0.pingMs != nil })
            .min(by: { ($0.pingMs ?? Int.max) < ($1.pingMs ?? Int.max) }) {
            selectedServerID = best.id
        }

        persistServers()
        persistSelection()

        if !servers.contains(where: { $0.pingMs != nil }) {
            alert = StoreAlert(
                title: "Пинг недоступен",
                message: "Не удалось измерить задержку ни до одного сервера. Проверьте подключение к интернету и повторите попытку."
            )
        }
    }

    /// Активация по ключу или загрузка по прямой ссылке.
    /// Бросает ошибку с русским описанием; при ошибке активации по ключу
    /// введённые ключ и ссылка могли уже сохраниться (если API ответил успешно).
    func activate(input rawInput: String) async throws {
        guard !isBusy else { throw WengallbiError.busy }
        let input = try ActivationInput.parse(rawInput)
        switch input {
        case .key(let key):
            try await activate(key: key)
        case .link(let urlString):
            try await activate(link: urlString)
        }
    }

    /// Полный сброс подписки, ключа, серверов и кэша.
    /// Во время обновления или пинга сброс не выполняется, чтобы не смешать
    /// результаты фоновой операции с очищенным состоянием.
    func resetAll() {
        guard !isBusy else { return }
        credentials = nil
        profile = nil
        servers = []
        selectedServerID = nil
        keychain.delete()
        defaults.removeObject(forKey: DefaultsKey.servers)
        defaults.removeObject(forKey: DefaultsKey.profile)
        defaults.removeObject(forKey: DefaultsKey.selectedServer)
    }

    // MARK: - Активация

    private func activate(key: String) async throws {
        let info = try await ActivationClient.activate(key: key)

        // Активация успешна — новая подписка заменяет старую.
        let resolvedKey = info.key.flatMap { $0.isEmpty ? nil : $0 } ?? key
        credentials = SubscriptionCredentials(activationKey: resolvedKey, subscriptionURL: info.subscriptionURL)
        profile = SubscriptionProfile(info: info, source: .activationKey)
        servers = []
        selectedServerID = nil
        persistCredentials()
        persistProfile()
        persistServers()
        persistSelection()

        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let fetched = try await fetchSubscription(from: info.subscriptionURL)
            apply(servers: fetched.servers)
            await applySubscriptionMetadata(headers: fetched.headers)
            markUpdated()
        } catch {
            throw WengallbiError.activationFailed(
                "Ключ активирован, но подписку загрузить не удалось: \(Self.message(for: error)) Закройте окно и нажмите «Обновить подписку»."
            )
        }
    }

    private func activate(link urlString: String) async throws {
        isRefreshing = true
        defer { isRefreshing = false }

        // Сначала скачиваем и проверяем подписку, и только потом заменяем старую.
        // Прямая ссылка считается полноценной подпиской — WGL-ключ не обязателен.
        let fetched = try await fetchSubscription(from: urlString)
        credentials = SubscriptionCredentials(activationKey: nil, subscriptionURL: urlString)
        profile = SubscriptionProfile(source: .directLink)
        apply(servers: fetched.servers)
        await applySubscriptionMetadata(headers: fetched.headers)
        markUpdated()
        persistCredentials()
        persistProfile()
    }

    // MARK: - Загрузка и применение

    private struct FetchedSubscription {
        let servers: [VPNServer]
        let headers: [String: String]
    }

    private func fetchSubscription(from urlString: String) async throws -> FetchedSubscription {
        guard let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            throw WengallbiError.invalidSubscriptionLink
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 25
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        request.setValue("WengallbiPN-iOS/1.0", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw WengallbiError.network(NetworkErrorText.message(for: error))
        }

        guard let http = response as? HTTPURLResponse else {
            throw WengallbiError.subscriptionFetchFailed("Сервер вернул неожиданный ответ.")
        }
        guard (200...299).contains(http.statusCode) else {
            throw WengallbiError.subscriptionFetchFailed("Сервер ответил HTTP \(http.statusCode).")
        }
        guard let raw = String(data: data, encoding: .utf8) else {
            throw WengallbiError.subscriptionFetchFailed("Ответ сервера не удалось прочитать как UTF-8.")
        }
        if SubscriptionParser.looksLikeHTML(raw) {
            throw WengallbiError.subscriptionLooksLikeHTML
        }

        let parsed = SubscriptionParser.parse(raw)
        guard !parsed.isEmpty else {
            throw WengallbiError.subscriptionEmpty
        }
        var headers: [String: String] = [:]
        for (key, value) in http.allHeaderFields {
            headers[String(describing: key).lowercased()] = String(describing: value)
        }
        return FetchedSubscription(servers: parsed, headers: headers)
    }

    // MARK: - Метаданные подписки (заголовки и кабинет)

    /// Разбирает Subscription-Userinfo и (при наличии) запрашивает кабинет
    /// по токену из Profile-Web-Page-Url. Ошибка кабинета не отменяет
    /// загрузку подписки — она уже активна.
    private func applySubscriptionMetadata(headers: [String: String]) async {
        if let userInfo = nonEmpty(headers["subscription-userinfo"]) {
            applyUserInfo(userInfo)
        }
        if let pageURL = nonEmpty(headers["profile-web-page-url"]),
           let cabinet = try? await ActivationClient.fetchCabinet(profileWebPageURL: pageURL) {
            applyCabinet(cabinet)
        }
        persistCredentials()
        persistProfile()
    }

    /// Subscription-Userinfo: upload=…; download=…; total=…; expire=<unix>.
    private func applyUserInfo(_ raw: String) {
        var upload: Int64 = 0
        var download: Int64 = 0
        var total: Int64 = 0
        var expire: Int64 = 0
        var hasTraffic = false

        for part in raw.split(separator: ";") {
            guard let equals = part.firstIndex(of: "=") else { continue }
            let key = String(part[..<equals])
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            let value = String(part[part.index(after: equals)...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard let number = Int64(value) else { continue }
            switch key {
            case "upload":
                upload = number
                hasTraffic = true
            case "download":
                download = number
                hasTraffic = true
            case "total":
                total = number
                hasTraffic = true
            case "expire":
                expire = number
            default:
                break
            }
        }

        var current = ensureProfile()
        if hasTraffic {
            current.trafficUsed = max(0, upload + download)
            current.trafficTotal = max(0, total)
        }
        if expire > 0 {
            let expiry = Date(timeIntervalSince1970: TimeInterval(expire))
            current.expiresAt = expiry
            current.expiresAtRaw = expiry.ISO8601Format()
            let calendar = Calendar.current
            current.daysLeftAtActivation = max(
                0,
                calendar.dateComponents(
                    [.day],
                    from: calendar.startOfDay(for: Date()),
                    to: calendar.startOfDay(for: expiry)
                ).day ?? 0
            )
        }
        profile = current
    }

    /// Данные кабинета: тариф, даты, устройства, ключ, имя клиента.
    private func applyCabinet(_ info: CabinetInfo) {
        var current = ensureProfile()
        if let value = nonEmpty(info.tariffName) { current.tariffName = value }
        if let value = nonEmpty(info.status) { current.status = value }
        if let value = (nonEmpty(info.activatedAt) ?? nonEmpty(info.startDate)) {
            current.activatedAtRaw = value
        }
        if let value = nonEmpty(info.expiresAt) {
            current.expiresAtRaw = value
            current.expiresAt = AppDateParser.parseDate(value)
        }
        if let days = info.daysLeft, days >= 0 {
            current.daysLeftAtActivation = days
        }

        var monthsChanged = false
        if let duration = info.durationMonths, duration > 0 {
            current.durationMonths = duration
            monthsChanged = true
        }
        if let bonus = info.bonusMonths, bonus > 0 {
            current.bonusMonths = bonus
            monthsChanged = true
        }
        if monthsChanged {
            let total = (current.durationMonths ?? 0) + (current.bonusMonths ?? 0)
            if total > 0, (current.totalMonths ?? 0) <= 0 {
                current.totalMonths = total
            }
        }
        if let devices = info.devicesLimit, devices > 0 {
            current.tariffDevices = devices
        }
        if let name = nonEmpty(info.clientName) {
            current.clientName = name
        }
        profile = current

        if let key = nonEmpty(info.subscriptionKey) {
            let normalized = ActivationInput.normalizeKey(key) ?? key
            var updatedCredentials = credentials ?? SubscriptionCredentials(activationKey: nil, subscriptionURL: "")
            updatedCredentials.activationKey = normalized
            credentials = updatedCredentials
        }
    }

    private func ensureProfile() -> SubscriptionProfile {
        if let profile { return profile }
        let hasKey = !(credentials?.activationKey ?? "").isEmpty
        let created = SubscriptionProfile(source: hasKey ? .activationKey : .directLink)
        profile = created
        return created
    }

    private func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private func apply(servers fresh: [VPNServer]) {
        let previousSelection = selectedServerID
        servers = fresh
        if let previousSelection, fresh.contains(where: { $0.id == previousSelection }) {
            selectedServerID = previousSelection
        } else {
            selectedServerID = fresh.first?.id
        }
        persistServers()
        persistSelection()
    }

    private func markUpdated() {
        if var existing = profile {
            existing.lastUpdatedAt = Date()
            profile = existing
        } else {
            let source: SubscriptionSource = credentials?.activationKey == nil ? .directLink : .activationKey
            profile = SubscriptionProfile(source: source, lastUpdatedAt: Date())
        }
        persistProfile()
    }

    // MARK: - Персистентность

    private func loadState() {
        let decoder = JSONDecoder()

        if let data = defaults.data(forKey: DefaultsKey.servers),
           let decoded = try? decoder.decode([VPNServer].self, from: data) {
            servers = decoded
        }
        if let data = defaults.data(forKey: DefaultsKey.profile),
           let decoded = try? decoder.decode(SubscriptionProfile.self, from: data) {
            profile = decoded
        }
        if let data = keychain.load(),
           let decoded = try? decoder.decode(SubscriptionCredentials.self, from: data) {
            credentials = decoded
        }
        if let storedSelection = defaults.string(forKey: DefaultsKey.selectedServer),
           servers.contains(where: { $0.id == storedSelection }) {
            selectedServerID = storedSelection
        } else {
            selectedServerID = servers.first?.id
        }
        if credentials != nil && profile == nil {
            let hasKey = !(credentials?.activationKey ?? "").isEmpty
            profile = SubscriptionProfile(source: hasKey ? .activationKey : .directLink)
        }
    }

    private func persistCredentials() {
        guard let credentials else {
            keychain.delete()
            return
        }
        guard let data = try? JSONEncoder().encode(credentials) else { return }
        keychain.save(data)
    }

    private func persistProfile() {
        guard let profile, let data = try? JSONEncoder().encode(profile) else {
            defaults.removeObject(forKey: DefaultsKey.profile)
            return
        }
        defaults.set(data, forKey: DefaultsKey.profile)
    }

    private func persistServers() {
        guard let data = try? JSONEncoder().encode(servers) else { return }
        defaults.set(data, forKey: DefaultsKey.servers)
    }

    private func persistSelection() {
        if let selectedServerID {
            defaults.set(selectedServerID, forKey: DefaultsKey.selectedServer)
        } else {
            defaults.removeObject(forKey: DefaultsKey.selectedServer)
        }
    }

    private static func message(for error: Error) -> String {
        if let error = error as? WengallbiError {
            return error.errorDescription ?? "Неизвестная ошибка."
        }
        return error.localizedDescription
    }
}
