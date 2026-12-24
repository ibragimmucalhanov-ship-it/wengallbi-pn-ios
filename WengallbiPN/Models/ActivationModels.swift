import Foundation

/// Данные успешной активации ключа, полученные от wengallbi.pro.
struct ActivationInfo: Codable, Equatable, Sendable {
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
    let subscriptionURL: String
}

/// Данные подписки из личного кабинета Wengallbi.
/// Запрашиваются по токену из заголовка `Profile-Web-Page-Url` (`/lk/<token>`).
struct CabinetInfo: Codable, Equatable, Sendable {
    var tariffName: String?
    var status: String?
    var activatedAt: String?
    var startDate: String?
    var expiresAt: String?
    var daysLeft: Int?
    var durationMonths: Int?
    var bonusMonths: Int?
    var devicesLimit: Int?
    var subscriptionKey: String?
    var clientName: String?
}

/// Секреты подписки. Хранятся в Keychain, а не в UserDefaults.
struct SubscriptionCredentials: Codable, Equatable, Sendable {
    var activationKey: String?
    var subscriptionURL: String

    /// Замаскированный ключ для показа в интерфейсе.
    var maskedKey: String? {
        guard let key = activationKey, !key.isEmpty else { return nil }
        let parts = key.split(separator: "-")
        guard parts.count == 5 else { return key }
        return "WGL-•••••-•••••-•••••-\(parts[4])"
    }
}

/// Пользовательский ввод на экране активации: ключ или прямая ссылка.
enum ActivationInput: Equatable {
    case key(String)
    case link(String)

    static func parse(_ raw: String) throws -> ActivationInput {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw WengallbiError.invalidActivationInput
        }

        let lower = trimmed.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") {
            guard let components = URLComponents(string: trimmed),
                  let scheme = components.scheme?.lowercased(),
                  scheme == "http" || scheme == "https",
                  let host = components.host,
                  !host.isEmpty else {
                throw WengallbiError.invalidSubscriptionLink
            }
            return .link(trimmed)
        }

        if trimmed.contains("://") {
            throw WengallbiError.invalidActivationInput
        }

        guard let key = normalizeKey(trimmed) else {
            throw WengallbiError.invalidKeyFormat
        }
        return .key(key)
    }

    /// Приводит ключ к виду WGL-XXXXX-XXXXX-XXXXX-XXXXX.
    /// Логика совпадает с сервером активации: оставляем ASCII-буквы и цифры,
    /// убираем префикс WGL, берём первые 20 символов.
    static func normalizeKey(_ raw: String) -> String? {
        var cleaned = ""
        for scalar in raw.unicodeScalars where scalar.isASCII {
            let isDigit = scalar.value >= 48 && scalar.value <= 57
            let isUpper = scalar.value >= 65 && scalar.value <= 90
            let isLower = scalar.value >= 97 && scalar.value <= 122
            if isDigit || isUpper || isLower {
                cleaned.unicodeScalars.append(scalar)
            }
        }
        cleaned = cleaned.uppercased()
        if cleaned.hasPrefix("WGL") {
            cleaned.removeFirst(3)
        }
        let rawKey = String(cleaned.prefix(20))
        guard rawKey.count == 20 else { return nil }
        let characters = Array(rawKey)
        func group(_ start: Int) -> String {
            String(characters[start..<(start + 5)])
        }
        return "WGL-\(group(0))-\(group(5))-\(group(10))-\(group(15))"
    }
}
