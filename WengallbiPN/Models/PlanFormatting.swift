import Foundation

/// Форматирование сроков, трафика и сводок подписки в стиле Windows-версии.
enum PlanFormatting {
    /// «73 г.», «1 г. 2 мес. 3 дн.» (короткая форма как в Windows).
    static func span(from: Date, to: Date, short: Bool = true, calendar: Calendar = .current) -> String {
        guard to > from else { return short ? "0 дн." : "0 дней" }
        var years = 0
        var months = 0
        var cursor = from
        while let next = calendar.date(byAdding: .year, value: 1, to: cursor), next <= to {
            cursor = next
            years += 1
        }
        while let next = calendar.date(byAdding: .month, value: 1, to: cursor), next <= to {
            cursor = next
            months += 1
        }
        let days = max(0, calendar.dateComponents([.day], from: cursor, to: to).day ?? 0)
        var parts: [String] = []
        if years > 0 {
            parts.append(short ? "\(years) г." : count(years, one: "год", few: "года", many: "лет"))
        }
        if months > 0 {
            parts.append(short ? "\(months) мес." : count(months, one: "месяц", few: "месяца", many: "месяцев"))
        }
        if days > 0 {
            parts.append(short ? "\(days) дн." : count(days, one: "день", few: "дня", many: "дней"))
        }
        if parts.isEmpty {
            return short ? "0 дн." : "0 дней"
        }
        return parts.joined(separator: " ")
    }

    /// «1 г. 2 мес.» по числу месяцев.
    static func months(_ totalMonths: Int, short: Bool = true) -> String {
        let years = totalMonths / 12
        let months = totalMonths % 12
        var parts: [String] = []
        if years > 0 {
            parts.append(short ? "\(years) г." : count(years, one: "год", few: "года", many: "лет"))
        }
        if months > 0 {
            parts.append(short ? "\(months) мес." : count(months, one: "месяц", few: "месяца", many: "месяцев"))
        }
        if parts.isEmpty {
            return short ? "0 мес." : "0 месяцев"
        }
        return parts.joined(separator: " ")
    }

    /// 1024-байтные единицы, как в Windows-клиенте.
    static func bytes(_ value: Int64) -> String {
        let bytes = max(0, value)
        if bytes < 1024 {
            return "\(bytes) Б"
        }
        let kb = Double(bytes) / 1024.0
        if kb < 1024.0 {
            return String(format: "%.1f КБ", kb)
        }
        let mb = kb / 1024.0
        if mb < 1024.0 {
            return String(format: "%.2f МБ", mb)
        }
        let gb = mb / 1024.0
        if gb < 1024.0 {
            return String(format: "%.2f ГБ", gb)
        }
        let tb = gb / 1024.0
        return String(format: "%.2f ТБ", tb)
    }

    private static func count(_ n: Int, one: String, few: String, many: String) -> String {
        let mod10 = n % 10
        let mod100 = n % 100
        let word: String
        if mod10 == 1 && mod100 != 11 {
            word = one
        } else if mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14) {
            word = few
        } else {
            word = many
        }
        return "\(n) \(word)"
    }
}

extension SubscriptionProfile {
    /// «Тариф X» / «Подписка активна» / «Подписка истекла».
    var planTitle: String {
        if isExpired { return "Подписка истекла" }
        if let tariffName, !tariffName.isEmpty {
            if tariffName.lowercased().hasPrefix("тариф") { return tariffName }
            return "Тариф \(tariffName)"
        }
        return "Подписка активна"
    }

    var activatedAtText: String? {
        if let activatedAt {
            return AppDateParser.displayString(activatedAt)
        }
        return activatedAtRaw
    }

    /// Общий срок подписки: по датам start→expires, иначе по total_months
    /// (или duration_months + bonus_months).
    var planTotalText: String? {
        if let start = activatedAt, let end = expiresAt, end > start {
            return PlanFormatting.span(from: start, to: end, short: true)
        }
        let monthsFromParts = (durationMonths ?? 0) + (bonusMonths ?? 0)
        let months = (totalMonths ?? 0) > 0 ? (totalMonths ?? 0) : monthsFromParts
        if months > 0 {
            return PlanFormatting.months(months, short: true)
        }
        return nil
    }

    /// Остаток: по дате окончания, иначе по days_left.
    var planRemainingText: String? {
        if let expiresAt {
            if expiresAt <= Date() { return "0 дн." }
            return PlanFormatting.span(from: Date(), to: expiresAt, short: true)
        }
        if let days = daysLeftAtActivation, days >= 0 {
            let end = Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
            return PlanFormatting.span(from: Date(), to: end, short: true)
        }
        return nil
    }

    /// «73 г. · осталось 72 г. 11 мес. 25 дн.» — как в Windows.
    var planPeriodText: String {
        if isExpired { return "срок истёк" }
        let total = planTotalText
        let left = planRemainingText
        if let total, let left {
            return "\(total) · осталось \(left)"
        }
        if let left {
            return "осталось \(left)"
        }
        if let total {
            return total
        }
        return "—"
    }

    /// «1.24 ГБ из 100.00 ГБ» или nil, если лимит неизвестен.
    var trafficText: String? {
        guard let total = trafficTotal, total > 0 else { return nil }
        let used = max(0, trafficUsed ?? 0)
        return "\(PlanFormatting.bytes(used)) из \(PlanFormatting.bytes(total))"
    }

    var devicesText: String {
        if let tariffDevices, tariffDevices > 0 {
            return "\(tariffDevices)"
        }
        return "—"
    }
}
