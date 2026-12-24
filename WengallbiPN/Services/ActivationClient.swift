import Foundation

/// Клиент публичного API активации Wengallbi PN.
/// POST https://wengallbi.pro/api/activate с JSON {"key":"WGL-..."} возвращает
/// данные подписки, включая ссылку `vpn_subscription_url`.
enum ActivationClient {
    static let activateURL = URL(string: "https://wengallbi.pro/api/activate")!
    static let cabinetHost = "app.wengallbi.pro"
    static let cabinetAPIPath = "/api/cabinet/"

    static func activate(key: String) async throws -> ActivationInfo {
        var request = URLRequest(url: activateURL)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("WengallbiPN-iOS/1.0", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["key": key], options: [])

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw WengallbiError.network("Нет связи с сервером активации. \(NetworkErrorText.message(for: error))")
        }

        guard let http = response as? HTTPURLResponse else {
            throw WengallbiError.activationFailed("Сервер активации вернул неожиданный ответ.")
        }

        let envelope = try? JSONDecoder().decode(ActivationEnvelope.self, from: data)

        guard (200...299).contains(http.statusCode) else {
            if let message = envelope?.error, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw WengallbiError.activationFailed(message)
            }
            if let message = extractError(from: data), !message.isEmpty {
                throw WengallbiError.activationFailed(message)
            }
            throw WengallbiError.activationFailed("Не удалось активировать подписку (HTTP \(http.statusCode)).")
        }

        guard let envelope else {
            if let message = extractError(from: data), !message.isEmpty {
                throw WengallbiError.activationFailed(message)
            }
            throw WengallbiError.activationFailed("Сервер активации вернул неожиданный ответ (HTTP \(http.statusCode)).")
        }

        if let message = envelope.error, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw WengallbiError.activationFailed(message)
        }

        guard let subscription = envelope.subscription else {
            throw WengallbiError.activationFailed("Сервер не вернул данные подписки.")
        }

        let urlString = (subscription.vpnSubscriptionURL ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !urlString.isEmpty else {
            throw WengallbiError.activationFailed("Ключ активирован, но в подписке ещё нет ссылки на VPN. Обратитесь к менеджеру.")
        }
        guard let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            throw WengallbiError.activationFailed("Сервер вернул некорректную ссылку на подписку.")
        }

        return ActivationInfo(
            key: subscription.key,
            clientName: subscription.clientName,
            tariffName: subscription.tariffName,
            tariffDevices: subscription.tariffDevices,
            durationMonths: subscription.durationMonths,
            bonusMonths: subscription.bonusMonths,
            totalMonths: subscription.totalMonths,
            expiresAt: subscription.expiresAt,
            daysLeft: subscription.daysLeft,
            status: subscription.status,
            activatedAt: subscription.activatedAt,
            brand: subscription.brand,
            subscriptionURL: urlString
        )
    }

    /// Дополнительные данные подписки из личного кабинета Wengallbi.
    /// Токен берётся из последнего сегмента пути ссылки вида
    /// `https://app.wengallbi.pro/lk/<token>` (заголовок Profile-Web-Page-Url).
    static func fetchCabinet(profileWebPageURL: String) async throws -> CabinetInfo {
        guard let token = cabinetToken(from: profileWebPageURL) else {
            throw WengallbiError.activationFailed("В ссылке кабинета нет токена.")
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = cabinetHost
        components.path = cabinetAPIPath + token
        guard let apiURL = components.url else {
            throw WengallbiError.activationFailed("Некорректная ссылка кабинета.")
        }

        var request = URLRequest(url: apiURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("WengallbiPN-iOS/1.0", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw WengallbiError.network("Нет связи с кабинетом. \(NetworkErrorText.message(for: error))")
        }

        guard let http = response as? HTTPURLResponse else {
            throw WengallbiError.activationFailed("Кабинет вернул неожиданный ответ.")
        }
        guard (200...299).contains(http.statusCode) else {
            if let message = extractError(from: data), !message.isEmpty {
                throw WengallbiError.activationFailed(message)
            }
            throw WengallbiError.activationFailed("Кабинет ответил HTTP \(http.statusCode).")
        }
        guard let envelope = try? JSONDecoder().decode(CabinetEnvelope.self, from: data) else {
            if let message = extractError(from: data), !message.isEmpty {
                throw WengallbiError.activationFailed(message)
            }
            throw WengallbiError.activationFailed("Кабинет вернул неожиданный ответ.")
        }
        if let message = envelope.error, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw WengallbiError.activationFailed(message)
        }
        guard let subscription = envelope.subscription else {
            throw WengallbiError.activationFailed("В ответе кабинета нет подписки.")
        }

        let clientName: String?
        if let name = subscription.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            clientName = name
        } else if let name = subscription.clientName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            clientName = name
        } else {
            clientName = envelope.user?.displayName
        }

        return CabinetInfo(
            tariffName: subscription.tariffName,
            status: subscription.status,
            activatedAt: subscription.activatedAt,
            startDate: subscription.startDate,
            expiresAt: subscription.expiresAt,
            daysLeft: subscription.daysLeft,
            durationMonths: subscription.durationMonths,
            bonusMonths: subscription.bonusMonths,
            devicesLimit: subscription.devicesLimit,
            subscriptionKey: subscription.subscriptionKey,
            clientName: clientName
        )
    }

    /// Извлекает токен из ссылки кабинета (`.../lk/<token>`).
    static func cabinetToken(from profileWebPageURL: String) -> String? {
        let trimmed = profileWebPageURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            return nil
        }
        let parts = url.pathComponents.filter { $0 != "/" && !$0.isEmpty }
        guard let last = parts.last else { return nil }
        let decoded = last.removingPercentEncoding ?? last
        return decoded.isEmpty ? nil : decoded
    }

    private static func extractError(from data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data, options: []),
              let dictionary = object as? [String: Any] else {
            return nil
        }
        if let error = dictionary["error"] as? String {
            return error
        }
        if let message = dictionary["message"] as? String {
            return message
        }
        return nil
    }

    // MARK: - Модель ответа

    private struct ActivationEnvelope: Decodable {
        let error: String?
        let subscription: SubscriptionPayload?

        private struct SubscriptionPayload: Decodable {
            let key: String?
            let clientName: String?
            let tariffName: String?
            let tariffDevices: Int?
            let durationMonths: Int?
            let bonusMonths: Int?
            let totalMonths: Int?
            let expiresAt: String?
            let daysLeft: Int?
            let status: String?
            let activatedAt: String?
            let brand: String?
            let vpnSubscriptionURL: String?

            enum CodingKeys: String, CodingKey {
                case key
                case clientName = "client_name"
                case tariffName = "tariff_name"
                case tariffDevices = "tariff_devices"
                case durationMonths = "duration_months"
                case bonusMonths = "bonus_months"
                case totalMonths = "total_months"
                case expiresAt = "expires_at"
                case daysLeft = "days_left"
                case status
                case activatedAt = "activated_at"
                case brand
                case vpnSubscriptionURL = "vpn_subscription_url"
            }
        }
    }

    private struct CabinetEnvelope: Decodable {
        let error: String?
        let subscription: SubscriptionPayload?
        let user: UserPayload?

        private struct SubscriptionPayload: Decodable {
            let tariffName: String?
            let status: String?
            let activatedAt: String?
            let startDate: String?
            let expiresAt: String?
            let daysLeft: Int?
            let durationMonths: Int?
            let bonusMonths: Int?
            let devicesLimit: Int?
            let subscriptionKey: String?
            let name: String?
            let clientName: String?

            enum CodingKeys: String, CodingKey {
                case tariffName = "tariff_name"
                case status
                case activatedAt = "activated_at"
                case startDate = "start_date"
                case expiresAt = "expires_at"
                case daysLeft = "days_left"
                case durationMonths = "duration_months"
                case bonusMonths = "bonus_months"
                case devicesLimit = "devices_limit"
                case subscriptionKey = "subscription_key"
                case name
                case clientName = "client_name"
            }
        }

        private struct UserPayload: Decodable {
            let displayName: String?

            enum CodingKeys: String, CodingKey {
                case displayName = "display_name"
            }
        }
    }
}
