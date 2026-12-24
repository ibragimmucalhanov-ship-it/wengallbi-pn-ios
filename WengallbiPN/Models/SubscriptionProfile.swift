import Foundation

/// Откуда взята подписка.
enum SubscriptionSource: String, Codable, Equatable, Sendable {
    case activationKey
    case directLink

    var title: String {
        switch self {
        case .activationKey: return "Ключ активации"
        case .directLink: return "Прямая ссылка"
        }
    }
}

/// Метаданные подписки для экранов «Серверы» и «Профиль».
/// Данные объединяются из API активации, заголовков подписки и кабинета.
struct SubscriptionProfile: Codable, Equatable, Sendable {
    var source: SubscriptionSource
    var clientName: String?
    var tariffName: String?
    var tariffDevices: Int?
    var durationMonths: Int?
    var bonusMonths: Int?
    var totalMonths: Int?
    var expiresAtRaw: String?
    var expiresAt: Date?
    var daysLeftAtActivation: Int?
    var status: String?
    var activatedAtRaw: String?
    var brand: String?
    var lastUpdatedAt: Date?
    var trafficUsed: Int64? = nil
    var trafficTotal: Int64? = nil

    init(source: SubscriptionSource, lastUpdatedAt: Date? = nil) {
        self.source = source
        self.lastUpdatedAt = lastUpdatedAt
    }

    init(info: ActivationInfo, source: SubscriptionSource) {
        self.source = source
        self.clientName = info.clientName
        self.tariffName = info.tariffName
        self.tariffDevices = info.tariffDevices
        self.durationMonths = info.durationMonths
        self.bonusMonths = info.bonusMonths
        self.totalMonths = info.totalMonths
        self.expiresAtRaw = info.expiresAt
        self.expiresAt = AppDateParser.parseDate(info.expiresAt)
        self.daysLeftAtActivation = info.daysLeft
        self.status = info.status
        self.activatedAtRaw = info.activatedAt
        self.brand = info.brand
        self.lastUpdatedAt = nil
    }

    var activatedAt: Date? {
        AppDateParser.parseDate(activatedAtRaw)
    }

    var isExpired: Bool {
        if let expiresAt {
            let calendar = Calendar.current
            return calendar.startOfDay(for: expiresAt) < calendar.startOfDay(for: Date())
        }
        return (status ?? "").lowercased() == "expired"
    }

    /// Дней осталось: считается от даты окончания, а при её отсутствии
    /// используется значение, полученное при активации/из заголовков.
    var daysLeft: Int? {
        if let expiresAt {
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            let end = calendar.startOfDay(for: expiresAt)
            return max(0, calendar.dateComponents([.day], from: today, to: end).day ?? 0)
        }
        return daysLeftAtActivation
    }

    var statusTitle: String {
        if isExpired { return "Истекла" }
        switch (status ?? "").lowercased() {
        case "active": return "Активна"
        case "expiring": return "Истекает"
        case "expired": return "Истекла"
        default: return "Активна"
        }
    }

    /// «Осталось 30 дн.», «Срок действия истёк» и т. п.
    var expirySummary: String? {
        if isExpired { return "Срок действия истёк" }
        guard let daysLeft else { return nil }
        if daysLeft == 0 { return "Срок действия истекает сегодня" }
        return "Осталось \(daysLeft) дн."
    }

    var expiresAtText: String? {
        if let expiresAt {
            return AppDateParser.displayString(expiresAt)
        }
        return expiresAtRaw
    }

    /// Признак того, что в профиле уже есть данные подписки (нужно для
    /// отличия «подписка загружена» от пустого состояния).
    var hasPlanData: Bool {
        if lastUpdatedAt != nil { return true }
        if let tariffName, !tariffName.isEmpty { return true }
        if let clientName, !clientName.isEmpty { return true }
        if expiresAt != nil || activatedAt != nil { return true }
        if let daysLeftAtActivation, daysLeftAtActivation >= 0 { return true }
        if let totalMonths, totalMonths > 0 { return true }
        return false
    }

    /// Строка с тарифом: «Тариф · 2 месяца» (используется в старых местах).
    var planLine: String? {
        var parts: [String] = []
        if let tariffName, !tariffName.isEmpty {
            parts.append(tariffName)
        }
        if let totalMonths, totalMonths > 0 {
            parts.append(Self.monthsText(totalMonths))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    static func monthsText(_ months: Int) -> String {
        let mod10 = months % 10
        let mod100 = months % 100
        let word: String
        if mod10 == 1 && mod100 != 11 {
            word = "месяц"
        } else if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            word = "месяца"
        } else {
            word = "месяцев"
        }
        return "\(months) \(word)"
    }
}

/// Даты из API и локальные даты интерфейса.
enum AppDateParser {
    private static let isoWithFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let iso: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static let dayOnly: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let sqlDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM, HH:mm"
        return formatter
    }()

    /// Разбирает дату из ответа активации/кабинета (ISO 8601, дата без времени,
    /// PostgreSQL timestamp) в Date.
    static func parseDate(_ raw: String?) -> Date? {
        guard let value = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        if let date = isoWithFractionalSeconds.date(from: value) { return date }
        if let date = iso.date(from: value) { return date }
        if let date = dayOnly.date(from: value) { return date }
        if let date = sqlDateTime.date(from: value) { return date }
        if let date = sqlDateTime.date(from: value.replacingOccurrences(of: "T", with: " ")) { return date }
        return nil
    }

    static func displayString(_ date: Date) -> String {
        displayDateFormatter.string(from: date)
    }

    /// «сегодня, 14:02», «вчера, 09:10» или «23 декабря, 18:40».
    static func updatedAtText(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "сегодня, " + timeFormatter.string(from: date)
        }
        if calendar.isDateInYesterday(date) {
            return "вчера, " + timeFormatter.string(from: date)
        }
        return dateTimeFormatter.string(from: date)
    }
}
