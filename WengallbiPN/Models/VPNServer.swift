import Foundation

/// Протоколы, которые умеет распознавать парсер подписки.
enum ServerProtocol: String, Codable, CaseIterable, Hashable, Sendable {
    case vless
    case vmess
    case trojan
    case shadowsocks
    case hysteria2

    var title: String {
        switch self {
        case .vless: return "VLESS"
        case .vmess: return "VMess"
        case .trojan: return "Trojan"
        case .shadowsocks: return "Shadowsocks"
        case .hysteria2: return "Hysteria2"
        }
    }
}

/// Географическая привязка сервера, вычисленная по названию и хосту.
struct ServerLocation: Codable, Hashable, Sendable {
    var countryCode: String
    var countryName: String
    var city: String

    var isKnownCountry: Bool {
        CountryCatalog.isKnown(code: countryCode)
    }

    /// Флаг-эмодзи по коду страны; для неизвестной страны — глобус.
    var flag: String {
        guard countryCode.count == 2 else { return "🌐" }
        var result = ""
        for scalar in countryCode.uppercased().unicodeScalars {
            let value = 127397 + scalar.value
            guard let flagScalar = UnicodeScalar(value) else { continue }
            result.unicodeScalars.append(flagScalar)
        }
        return result.isEmpty ? "🌐" : result
    }

    /// Название для крупной подписи: город, если он известен, иначе страна.
    var title: String {
        city.isEmpty ? countryName : city
    }
}

/// Сервер из подписки.
///
/// Для реального VPN-движка сохраняется исходная ссылка `rawLink` — её можно
/// повторно разобрать в конфигурацию Xray внутри PacketTunnel.
struct VPNServer: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String
    let host: String
    let port: Int
    let proto: ServerProtocol
    let rawLink: String
    let location: ServerLocation
    var pingMs: Int?

    /// Очищенное название подписки без флагов-эмодзи по краям.
    var cleanedName: String {
        CountryCatalog.cleanDisplayName(name)
    }

    /// Крупный заголовок карточки по правилам Windows-версии: город для
    /// названий-стран, город как есть, служебные названия — без изменений.
    var displayTitle: String {
        CountryCatalog.title(for: name, location: location, fallbackHost: host)
    }

    /// Вторая строка: страна и протокол либо хост и протокол.
    var detailsLine: String {
        if location.isKnownCountry {
            return "\(location.countryName) · \(proto.title)"
        }
        return "\(host) · \(proto.title)"
    }
}

/// Стабильный идентификатор сервера для выбора и кэша.
/// FNV-1a от исходной ссылки: одинаковые ссылки после обновления подписки
/// сохраняют один и тот же id.
enum StableIdentifier {
    static func make(for link: String) -> String {
        var hash: UInt64 = 14695981039346656037
        for byte in link.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        let hex = String(hash, radix: 16)
        return "srv-" + String(repeating: "0", count: max(0, 16 - hex.count)) + hex
    }
}
