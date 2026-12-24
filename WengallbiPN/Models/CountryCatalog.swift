import Foundation

struct CountryEntry: Hashable, Sendable {
    let code: String
    let nameRu: String
    let nameEn: String
    let cityRu: String
    let cityEn: String
}

/// Справочник стран/городов и правила определения локации сервера.
///
/// Логика приведена в соответствие с Windows-версией:
/// 1. флаг-эмодзи в названии подписки (включая 🇪🇺);
/// 2. русское/английское название страны;
/// 3. город;
/// 4. служебные названия («ИИ-сервисы», «YouTube без рекламы», «Торренты») → Европа (EU);
/// 5. код страны в названии (например, NL-01) и в хосте (nl3.example.com, de-01.example.com).
enum CountryCatalog {
    static let entries: [CountryEntry] = [
        CountryEntry(code: "ru", nameRu: "Россия", nameEn: "Russia", cityRu: "Москва", cityEn: "Moscow"),
        CountryEntry(code: "de", nameRu: "Германия", nameEn: "Germany", cityRu: "Франкфурт", cityEn: "Frankfurt"),
        CountryEntry(code: "nl", nameRu: "Нидерланды", nameEn: "Netherlands", cityRu: "Амстердам", cityEn: "Amsterdam"),
        CountryEntry(code: "fr", nameRu: "Франция", nameEn: "France", cityRu: "Париж", cityEn: "Paris"),
        CountryEntry(code: "gb", nameRu: "Великобритания", nameEn: "United Kingdom", cityRu: "Лондон", cityEn: "London"),
        CountryEntry(code: "se", nameRu: "Швеция", nameEn: "Sweden", cityRu: "Стокгольм", cityEn: "Stockholm"),
        CountryEntry(code: "no", nameRu: "Норвегия", nameEn: "Norway", cityRu: "Осло", cityEn: "Oslo"),
        CountryEntry(code: "fi", nameRu: "Финляндия", nameEn: "Finland", cityRu: "Хельсинки", cityEn: "Helsinki"),
        CountryEntry(code: "pl", nameRu: "Польша", nameEn: "Poland", cityRu: "Варшава", cityEn: "Warsaw"),
        CountryEntry(code: "ch", nameRu: "Швейцария", nameEn: "Switzerland", cityRu: "Цюрих", cityEn: "Zurich"),
        CountryEntry(code: "at", nameRu: "Австрия", nameEn: "Austria", cityRu: "Вена", cityEn: "Vienna"),
        CountryEntry(code: "it", nameRu: "Италия", nameEn: "Italy", cityRu: "Милан", cityEn: "Milan"),
        CountryEntry(code: "es", nameRu: "Испания", nameEn: "Spain", cityRu: "Мадрид", cityEn: "Madrid"),
        CountryEntry(code: "cz", nameRu: "Чехия", nameEn: "Czechia", cityRu: "Прага", cityEn: "Prague"),
        CountryEntry(code: "ee", nameRu: "Эстония", nameEn: "Estonia", cityRu: "Таллин", cityEn: "Tallinn"),
        CountryEntry(code: "lv", nameRu: "Латвия", nameEn: "Latvia", cityRu: "Рига", cityEn: "Riga"),
        CountryEntry(code: "lt", nameRu: "Литва", nameEn: "Lithuania", cityRu: "Вильнюс", cityEn: "Vilnius"),
        CountryEntry(code: "bg", nameRu: "Болгария", nameEn: "Bulgaria", cityRu: "София", cityEn: "Sofia"),
        CountryEntry(code: "ro", nameRu: "Румыния", nameEn: "Romania", cityRu: "Бухарест", cityEn: "Bucharest"),
        CountryEntry(code: "be", nameRu: "Бельгия", nameEn: "Belgium", cityRu: "Брюссель", cityEn: "Brussels"),
        CountryEntry(code: "ie", nameRu: "Ирландия", nameEn: "Ireland", cityRu: "Дублин", cityEn: "Dublin"),
        CountryEntry(code: "pt", nameRu: "Португалия", nameEn: "Portugal", cityRu: "Лиссабон", cityEn: "Lisbon"),
        CountryEntry(code: "dk", nameRu: "Дания", nameEn: "Denmark", cityRu: "Копенгаген", cityEn: "Copenhagen"),
        CountryEntry(code: "gr", nameRu: "Греция", nameEn: "Greece", cityRu: "Афины", cityEn: "Athens"),
        CountryEntry(code: "ua", nameRu: "Украина", nameEn: "Ukraine", cityRu: "Киев", cityEn: "Kyiv"),
        CountryEntry(code: "tr", nameRu: "Турция", nameEn: "Turkey", cityRu: "Стамбул", cityEn: "Istanbul"),
        CountryEntry(code: "us", nameRu: "США", nameEn: "United States", cityRu: "Нью-Йорк", cityEn: "New York"),
        CountryEntry(code: "ca", nameRu: "Канада", nameEn: "Canada", cityRu: "Торонто", cityEn: "Toronto"),
        CountryEntry(code: "mx", nameRu: "Мексика", nameEn: "Mexico", cityRu: "Мехико", cityEn: "Mexico City"),
        CountryEntry(code: "br", nameRu: "Бразилия", nameEn: "Brazil", cityRu: "Сан-Паулу", cityEn: "Sao Paulo"),
        CountryEntry(code: "ar", nameRu: "Аргентина", nameEn: "Argentina", cityRu: "Буэнос-Айрес", cityEn: "Buenos Aires"),
        CountryEntry(code: "cl", nameRu: "Чили", nameEn: "Chile", cityRu: "Сантьяго", cityEn: "Santiago"),
        CountryEntry(code: "jp", nameRu: "Япония", nameEn: "Japan", cityRu: "Токио", cityEn: "Tokyo"),
        CountryEntry(code: "kr", nameRu: "Южная Корея", nameEn: "South Korea", cityRu: "Сеул", cityEn: "Seoul"),
        CountryEntry(code: "sg", nameRu: "Сингапур", nameEn: "Singapore", cityRu: "Сингапур", cityEn: "Singapore"),
        CountryEntry(code: "hk", nameRu: "Гонконг", nameEn: "Hong Kong", cityRu: "Гонконг", cityEn: "Hong Kong"),
        CountryEntry(code: "tw", nameRu: "Тайвань", nameEn: "Taiwan", cityRu: "Тайбэй", cityEn: "Taipei"),
        CountryEntry(code: "in", nameRu: "Индия", nameEn: "India", cityRu: "Мумбаи", cityEn: "Mumbai"),
        CountryEntry(code: "il", nameRu: "Израиль", nameEn: "Israel", cityRu: "Тель-Авив", cityEn: "Tel Aviv"),
        CountryEntry(code: "ae", nameRu: "ОАЭ", nameEn: "UAE", cityRu: "Дубай", cityEn: "Dubai"),
        CountryEntry(code: "au", nameRu: "Австралия", nameEn: "Australia", cityRu: "Сидней", cityEn: "Sydney"),
        CountryEntry(code: "nz", nameRu: "Новая Зеландия", nameEn: "New Zealand", cityRu: "Окленд", cityEn: "Auckland"),
        CountryEntry(code: "za", nameRu: "ЮАР", nameEn: "South Africa", cityRu: "Йоханнесбург", cityEn: "Johannesburg"),
        CountryEntry(code: "kz", nameRu: "Казахстан", nameEn: "Kazakhstan", cityRu: "Алматы", cityEn: "Almaty"),
        CountryEntry(code: "md", nameRu: "Молдова", nameEn: "Moldova", cityRu: "Кишинёв", cityEn: "Chisinau"),
        CountryEntry(code: "ge", nameRu: "Грузия", nameEn: "Georgia", cityRu: "Тбилиси", cityEn: "Tbilisi"),
        CountryEntry(code: "az", nameRu: "Азербайджан", nameEn: "Azerbaijan", cityRu: "Баку", cityEn: "Baku"),
        CountryEntry(code: "am", nameRu: "Армения", nameEn: "Armenia", cityRu: "Ереван", cityEn: "Yerevan"),
        CountryEntry(code: "eu", nameRu: "Европа", nameEn: "European Union", cityRu: "", cityEn: ""),
        CountryEntry(code: "hr", nameRu: "Хорватия", nameEn: "Croatia", cityRu: "Загреб", cityEn: "Zagreb"),
        CountryEntry(code: "th", nameRu: "Таиланд", nameEn: "Thailand", cityRu: "Бангкок", cityEn: "Bangkok"),
        CountryEntry(code: "ng", nameRu: "Нигерия", nameEn: "Nigeria", cityRu: "Лагос", cityEn: "Lagos"),
        CountryEntry(code: "by", nameRu: "Беларусь", nameEn: "Belarus", cityRu: "Минск", cityEn: "Minsk")
    ]

    private static let byCode: [String: CountryEntry] = {
        var result: [String: CountryEntry] = [:]
        for entry in entries {
            result[entry.code] = entry
        }
        return result
    }()

    /// Короткие названия и варианты, которых нет в полных названиях стран.
    private static let extraAliases: [(alias: String, code: String)] = [
        ("usa", "us"),
        ("сша", "us"),
        ("uk", "gb"),
        ("great britain", "gb"),
        ("britain", "gb"),
        ("англия", "gb"),
        ("england", "gb"),
        ("uae", "ae"),
        ("оаэ", "ae"),
        ("emirates", "ae"),
        ("holland", "nl"),
        ("голландия", "nl"),
        ("czech republic", "cz"),
        ("czechia", "cz"),
        ("чехия", "cz"),
        ("korea", "kr"),
        ("корея", "kr"),
        ("turkiye", "tr"),
        ("türkiye", "tr"),
        ("eu", "eu"),
        ("europe", "eu"),
        ("евросоюз", "eu")
    ]

    private static let servicePhrases: [String] = [
        "youtube без рекламы",
        "youtube premium",
        "youtube",
        "ии-сервисы",
        "ии сервисы",
        "ai-сервисы",
        "ai сервисы",
        "ии-сервис",
        "ai-сервис",
        "ai services",
        "ai service",
        "торренты",
        "torrents",
        "torrent"
    ]

    private static let serviceExactNames: Set<String> = ["ии", "ai"]

    /// Пары «название страны/алиас → запись», отсортированные от длинных к коротким.
    private static let nameLookup: [(phrase: String, entry: CountryEntry)] = {
        var items: [(String, CountryEntry)] = []
        for entry in entries {
            if !entry.nameRu.isEmpty { items.append((entry.nameRu, entry)) }
            if !entry.nameEn.isEmpty { items.append((entry.nameEn, entry)) }
        }
        for alias in extraAliases {
            if let entry = byCode[alias.code] {
                items.append((alias.alias, entry))
            }
        }
        return items
            .sorted { $0.0.count > $1.0.count }
            .map { (phrase: $0.0, entry: $0.1) }
    }()

    /// Пары «город → запись», отсортированные от длинных к коротким.
    private static let cityLookup: [(phrase: String, entry: CountryEntry)] = {
        var items: [(String, CountryEntry)] = []
        for entry in entries {
            if !entry.cityRu.isEmpty { items.append((entry.cityRu, entry)) }
            if !entry.cityEn.isEmpty { items.append((entry.cityEn, entry)) }
        }
        return items
            .sorted { $0.0.count > $1.0.count }
            .map { (phrase: $0.0, entry: $0.1) }
    }()

    /// Точные названия стран/алиасов (в нижнем регистре) для заголовка сервера.
    private static let countryNameKeys: Set<String> = {
        var keys = Set<String>()
        for entry in entries {
            if !entry.nameRu.isEmpty { keys.insert(exactKey(entry.nameRu)) }
            if !entry.nameEn.isEmpty { keys.insert(exactKey(entry.nameEn)) }
        }
        for alias in extraAliases {
            keys.insert(exactKey(alias.alias))
        }
        return keys
    }()

    /// Точные названия городов → русское название города.
    private static let cityNames: [String: String] = {
        var result: [String: String] = [:]
        for entry in entries where !entry.cityRu.isEmpty {
            if !entry.cityEn.isEmpty { result[exactKey(entry.cityEn)] = entry.cityRu }
            result[exactKey(entry.cityRu)] = entry.cityRu
        }
        return result
    }()

    /// Символы, которые Windows-версия считает «мусором» в начале/конце имени:
    /// эмодзи, региональные индикаторы, модификаторы и комбинирующие знаки.
    private static let noiseCharacters: CharacterSet = {
        var set = CharacterSet.symbols
        set.formUnion(CharacterSet.nonBaseCharacters)
        set.insert(charactersIn: "\u{FE0F}\u{200D}\u{20E3}\u{200B}\u{FEFF}")
        return set
    }()

    static func isKnown(code: String) -> Bool {
        byCode[code.lowercased()] != nil
    }

    static func countryName(for code: String) -> String? {
        byCode[code.lowercased()]?.nameRu
    }

    /// Определяет страну и город по имени сервера и хосту.
    static func resolve(name: String, host: String) -> ServerLocation {
        let sourceName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let flag = flagCode(in: sourceName)

        // 1. Флаг-эмодзи в названии подписки.
        if let flag, let entry = byCode[flag] {
            return location(entry: entry)
        }
        // 2. Русское/английское название страны (и короткие алиасы).
        if let entry = lookup(sourceName, in: nameLookup) {
            return location(entry: entry)
        }
        // 3. Город.
        if let entry = lookup(sourceName, in: cityLookup) {
            return location(entry: entry)
        }
        // 4. Служебные названия (ИИ-сервисы, YouTube без рекламы, Торренты) — Европа.
        if isServiceName(sourceName), let entry = byCode["eu"] {
            return location(entry: entry)
        }
        // 5. Код страны прямо в названии (NL-01, DE 02).
        if let code = uppercaseCode(in: sourceName), let entry = byCode[code] {
            return location(entry: entry)
        }
        // 6. Код страны в хосте (de-01.example.com, node.nl.example.com).
        if let code = hostCode(host), let entry = byCode[code] {
            return location(entry: entry)
        }

        let cleaned = cleanDisplayName(sourceName)
        // Флаг есть, но страны нет в справочнике: сохраняем код, чтобы флаг
        // всё равно отображался в интерфейсе.
        return ServerLocation(
            countryCode: flag ?? "",
            countryName: cleaned.isEmpty ? cleanDisplayName(host) : cleaned,
            city: ""
        )
    }

    /// Заголовок сервера, как в Windows-версии:
    /// - пустое имя → город/страна;
    /// - имя — только название страны → город;
    /// - имя — город → русское название города;
    /// - иначе имя как есть (включая «ИИ-сервисы», «YouTube без рекламы», «Торренты»).
    static func title(for name: String, location: ServerLocation, fallbackHost: String) -> String {
        let cleaned = cleanDisplayName(name)
        if cleaned.isEmpty {
            if location.isKnownCountry {
                if !location.city.isEmpty { return location.city }
                if !location.countryName.isEmpty { return location.countryName }
            }
            return fallbackHost
        }
        if isCountryNameOnly(cleaned) {
            if location.isKnownCountry {
                if !location.city.isEmpty { return location.city }
                if !location.countryName.isEmpty { return location.countryName }
            }
            return cleaned
        }
        if let city = localizedCity(for: cleaned) {
            return city
        }
        if location.isKnownCountry,
           !location.city.isEmpty,
           cleaned.caseInsensitiveCompare(location.city) == .orderedSame {
            return location.city
        }
        return cleaned
    }

    /// Убирает эмодзи/флаги и служебные разделители по краям названия.
    static func cleanDisplayName(_ name: String) -> String {
        guard !name.isEmpty else { return "" }
        let scalars = Array(name.unicodeScalars)
        var start = 0
        while start < scalars.count {
            let scalar = scalars[start]
            if scalar.properties.isWhitespace
                || noiseCharacters.contains(scalar)
                || isSeparator(scalar) {
                start += 1
            } else {
                break
            }
        }
        var end = scalars.count
        while end > start {
            let scalar = scalars[end - 1]
            if scalar.properties.isWhitespace
                || noiseCharacters.contains(scalar)
                || isSeparator(scalar) {
                end -= 1
            } else {
                break
            }
        }

        var result = ""
        for scalar in scalars[start..<end] where !isRegionalIndicator(scalar) {
            result.unicodeScalars.append(scalar)
        }
        // Схлопываем пробелы, оставшиеся после удаления флага из середины.
        var normalized = ""
        var previousWasSpace = false
        for character in result {
            if character.isWhitespace {
                if !previousWasSpace {
                    normalized.append(character)
                }
                previousWasSpace = true
            } else {
                normalized.append(character)
                previousWasSpace = false
            }
        }
        return normalized.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func isCountryNameOnly(_ text: String) -> Bool {
        countryNameKeys.contains(exactKey(text))
    }

    static func localizedCity(for text: String) -> String? {
        cityNames[exactKey(text)]
    }

    static func isServiceName(_ text: String) -> Bool {
        let key = exactKey(text)
        if serviceExactNames.contains(key) { return true }
        let lowered = text.lowercased()
        return servicePhrases.contains { containsPhrase(lowered, $0) }
    }

    // MARK: - Вспомогательные методы

    private static func location(entry: CountryEntry) -> ServerLocation {
        ServerLocation(countryCode: entry.code, countryName: entry.nameRu, city: entry.cityRu)
    }

    private static func lookup(
        _ text: String,
        in items: [(phrase: String, entry: CountryEntry)]
    ) -> CountryEntry? {
        guard !text.isEmpty else { return nil }
        for item in items where containsPhrase(text, item.phrase) {
            return item.entry
        }
        return nil
    }

    /// Поиск кода страны в хосте: доменная зона, поддомен или двухбуквенный
    /// фрагмент метки (nl3, de-01, se-ai).
    private static func hostCode(_ host: String) -> String? {
        let cleaned = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleaned.isEmpty else { return nil }
        let labels = cleaned.split(separator: ".").map(String.init)
        if labels.count >= 2 {
            let tld = labels[labels.count - 1]
            if tld.count == 2, byCode[tld] != nil { return tld }
            let secondLevel = labels[labels.count - 2]
            if secondLevel.count == 2, byCode[secondLevel] != nil { return secondLevel }
        }
        for label in labels {
            if let code = firstKnownCode(in: label) {
                return code
            }
        }
        return nil
    }

    private static func firstKnownCode(in label: String) -> String? {
        var run = ""
        for character in label {
            if character.isLetter {
                run.append(character)
            } else {
                if run.count == 2 {
                    let code = run.lowercased()
                    if byCode[code] != nil { return code }
                }
                run = ""
            }
        }
        if run.count == 2 {
            let code = run.lowercased()
            if byCode[code] != nil { return code }
        }
        return nil
    }

    /// Ищет двухбуквенный код страны в верхнем регистре как отдельное слово:
    /// «NL-01», «DE 03», «VPN US 2».
    private static func uppercaseCode(in text: String) -> String? {
        let tokens = text.components(separatedBy: CharacterSet.alphanumerics.inverted)
        for token in tokens where token.count == 2 {
            let isUppercaseASCII = token.unicodeScalars.allSatisfy { scalar in
                scalar.value >= 65 && scalar.value <= 90
            }
            guard isUppercaseASCII else { continue }
            let code = token.lowercased()
            if byCode[code] != nil {
                return code
            }
        }
        return nil
    }

    /// Ищет в строке эмодзи-флаг (пару региональных индикаторов).
    /// Возвращает две буквы в нижнем регистре, даже если страны нет в справочнике.
    private static func flagCode(in text: String) -> String? {
        let scalars = Array(text.unicodeScalars)
        guard scalars.count >= 2 else { return nil }
        var index = 0
        while index + 1 < scalars.count {
            let first = scalars[index].value
            let second = scalars[index + 1].value
            if isRegionalIndicatorValue(first), isRegionalIndicatorValue(second) {
                guard let firstScalar = UnicodeScalar(first - 0x1F1E6 + 65),
                      let secondScalar = UnicodeScalar(second - 0x1F1E6 + 65) else {
                    index += 1
                    continue
                }
                var code = ""
                code.unicodeScalars.append(firstScalar)
                code.unicodeScalars.append(secondScalar)
                return code.lowercased()
            }
            index += 1
        }
        return nil
    }

    private static func isRegionalIndicator(_ scalar: Unicode.Scalar) -> Bool {
        isRegionalIndicatorValue(scalar.value)
    }

    private static func isRegionalIndicatorValue(_ value: UInt32) -> Bool {
        (0x1F1E6...0x1F1FF).contains(value)
    }

    private static func isSeparator(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 124, 45, 0x2014, 0x2013, 0x00B7, 0x2022, 47, 58, 0xFF5C, 0xFF1A:
            return true
        default:
            return false
        }
    }

    private static func exactKey(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .folding(options: [.diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "ru_RU"))
    }

    /// Поиск фразы с учётом регистра и границ слова, чтобы «India» не
    /// срабатывала внутри «Indianapolis».
    private static func containsPhrase(_ haystack: String, _ needle: String) -> Bool {
        guard !needle.isEmpty else { return false }
        var searchRange = haystack.startIndex..<haystack.endIndex
        while let found = haystack.range(
            of: needle,
            options: [.caseInsensitive, .diacriticInsensitive],
            range: searchRange
        ) {
            let startsAtBoundary = found.lowerBound == haystack.startIndex
                || !isWordCharacter(haystack[haystack.index(before: found.lowerBound)])
            let endsAtBoundary = found.upperBound == haystack.endIndex
                || !isWordCharacter(haystack[found.upperBound])
            if startsAtBoundary && endsAtBoundary {
                return true
            }
            searchRange = found.upperBound..<haystack.endIndex
        }
        return false
    }

    private static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }
}
