import SwiftUI
import Foundation

/// Тема оформления. id совпадают с id тем в Windows-версии.
enum AppThemeID: String, CaseIterable, Identifiable, Hashable {
    case ember
    case crimson
    case graphite
    case ruby

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ember: return "Красно-чёрная"
        case .crimson: return "Тёмно-красная"
        case .graphite: return "Графит"
        case .ruby: return "Рубиновая ночь"
        }
    }
}

/// Вариант фона. id совпадают с id фонов в Windows-версии.
enum AppBackgroundID: String, CaseIterable, Identifiable, Hashable {
    case glow
    case grid
    case fog
    case minimal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .glow: return "Свечение"
        case .grid: return "Сетка"
        case .fog: return "Туман"
        case .minimal: return "Минимум"
        }
    }
}

/// Полная палитра одной темы (цвета взяты из Windows-версии Ember).
struct ThemePalette {
    let id: AppThemeID
    let name: String
    let background: Color
    let backgroundTop: Color
    let card: Color
    let cardDark: Color
    let cardRaised: Color
    let line: Color
    let lineStrong: Color
    let text: Color
    let textSecondary: Color
    let muted: Color
    let mutedSecondary: Color
    let accent: Color
    let accentLight: Color
    let accentDark: Color
    let accentDeep: Color
    let input: Color
    let danger: Color
    let ok: Color
}

/// Справочник тем. Значения RGB/ARGB перенесены из EmberTheme.cs.
enum ThemeCatalog {
    static let palettes: [ThemePalette] = [
        ThemePalette(
            id: .ember,
            name: "Красно-чёрная",
            background: Color(hex: 0x060608),
            backgroundTop: Color(hex: 0x0E0E13),
            card: Color(hex: 0x101016),
            cardDark: Color(hex: 0x0B0B0F),
            cardRaised: Color(hex: 0x131319),
            line: Color(hex: 0xFFFFFF, alpha: 25.0 / 255.0),
            lineStrong: Color(hex: 0xFFFFFF, alpha: 42.0 / 255.0),
            text: Color(hex: 0xF5F4F2),
            textSecondary: Color(hex: 0xB4B4BF),
            muted: Color(hex: 0x858590),
            mutedSecondary: Color(hex: 0x62626D),
            accent: Color(hex: 0xFF3347),
            accentLight: Color(hex: 0xFF6A76),
            accentDark: Color(hex: 0xC7162A),
            accentDeep: Color(hex: 0x6F0B16),
            input: Color(hex: 0x0A0A0E),
            danger: Color(hex: 0xFF7A8A),
            ok: Color(hex: 0xFFAAB2)
        ),
        ThemePalette(
            id: .crimson,
            name: "Тёмно-красная",
            background: Color(hex: 0x0F0508),
            backgroundTop: Color(hex: 0x1E070C),
            card: Color(hex: 0x1B0A0E),
            cardDark: Color(hex: 0x13070A),
            cardRaised: Color(hex: 0x260D13),
            line: Color(hex: 0xFFD2D6, alpha: 29.0 / 255.0),
            lineStrong: Color(hex: 0xFFD7DB, alpha: 52.0 / 255.0),
            text: Color(hex: 0xFBF2F3),
            textSecondary: Color(hex: 0xD8B1B7),
            muted: Color(hex: 0xB28A93),
            mutedSecondary: Color(hex: 0x7E5B63),
            accent: Color(hex: 0xFF455B),
            accentLight: Color(hex: 0xFF7E8A),
            accentDark: Color(hex: 0xC4192F),
            accentDeep: Color(hex: 0x750D19),
            input: Color(hex: 0x16070B),
            danger: Color(hex: 0xFF97A1),
            ok: Color(hex: 0xFFB5BB)
        ),
        ThemePalette(
            id: .graphite,
            name: "Графит",
            background: Color(hex: 0x08090B),
            backgroundTop: Color(hex: 0x101217),
            card: Color(hex: 0x121419),
            cardDark: Color(hex: 0x0D0F13),
            cardRaised: Color(hex: 0x181B21),
            line: Color(hex: 0xEBF2FF, alpha: 25.0 / 255.0),
            lineStrong: Color(hex: 0xEBF2FF, alpha: 44.0 / 255.0),
            text: Color(hex: 0xF2F4F7),
            textSecondary: Color(hex: 0xB6BECB),
            muted: Color(hex: 0x848E9D),
            mutedSecondary: Color(hex: 0x5F6875),
            accent: Color(hex: 0xFF3B4E),
            accentLight: Color(hex: 0xFF6F7D),
            accentDark: Color(hex: 0xC71C30),
            accentDeep: Color(hex: 0x6E0E19),
            input: Color(hex: 0x0B0C10),
            danger: Color(hex: 0xFF8A99),
            ok: Color(hex: 0xFFAAB4)
        ),
        ThemePalette(
            id: .ruby,
            name: "Рубиновая ночь",
            background: Color(hex: 0x0B0509),
            backgroundTop: Color(hex: 0x1D0913),
            card: Color(hex: 0x190A12),
            cardDark: Color(hex: 0x12070D),
            cardRaised: Color(hex: 0x240D19),
            line: Color(hex: 0xFFD2E9, alpha: 29.0 / 255.0),
            lineStrong: Color(hex: 0xFFD7EB, alpha: 52.0 / 255.0),
            text: Color(hex: 0xFAF1F6),
            textSecondary: Color(hex: 0xD3B1C1),
            muted: Color(hex: 0xA88B9A),
            mutedSecondary: Color(hex: 0x765E6B),
            accent: Color(hex: 0xF72F5A),
            accentLight: Color(hex: 0xFF6382),
            accentDark: Color(hex: 0xB71641),
            accentDeep: Color(hex: 0x660D24),
            input: Color(hex: 0x15070E),
            danger: Color(hex: 0xFF8EA8),
            ok: Color(hex: 0xFFA8B8)
        )
    ]

    private static let byID: [AppThemeID: ThemePalette] = {
        var result: [AppThemeID: ThemePalette] = [:]
        for palette in palettes {
            result[palette.id] = palette
        }
        return result
    }()

    static func palette(for id: AppThemeID) -> ThemePalette {
        byID[id] ?? palettes[0]
    }
}

/// Выбранные тема и фон. Хранятся в UserDefaults и доступны всем экранам
/// через EnvironmentObject; `Theme` читает палитру этого же объекта.
final class AppearanceStore: ObservableObject {
    static let shared = AppearanceStore()

    private enum Keys {
        static let theme = "wengallbi.theme"
        static let background = "wengallbi.background"
    }

    private let defaults: UserDefaults

    @Published private(set) var themeID: AppThemeID
    @Published private(set) var backgroundID: AppBackgroundID

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let storedTheme = defaults.string(forKey: Keys.theme) ?? AppThemeID.ember.rawValue
        let storedBackground = defaults.string(forKey: Keys.background) ?? AppBackgroundID.glow.rawValue
        self.themeID = AppThemeID(rawValue: storedTheme) ?? .ember
        self.backgroundID = AppBackgroundID(rawValue: storedBackground) ?? .glow
    }

    var palette: ThemePalette {
        ThemeCatalog.palette(for: themeID)
    }

    var selectionDescription: String {
        "\(themeID.title) · \(backgroundID.title)"
    }

    func selectTheme(_ id: AppThemeID) {
        guard themeID != id else { return }
        themeID = id
        defaults.set(id.rawValue, forKey: Keys.theme)
    }

    func selectBackground(_ id: AppBackgroundID) {
        guard backgroundID != id else { return }
        backgroundID = id
        defaults.set(id.rawValue, forKey: Keys.background)
    }
}
