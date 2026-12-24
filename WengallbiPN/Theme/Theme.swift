import SwiftUI

/// Фасад текущей палитры Wengallbi PN.
///
/// Раньше здесь были статические константы одной темы. Теперь значения
/// вычисляются из выбранной темы (`AppearanceStore`), поэтому все экраны,
/// карточки и акценты автоматически перекрашиваются при смене оформления.
enum Theme {
    private static var palette: ThemePalette {
        AppearanceStore.shared.palette
    }

    static var background: Color { palette.background }
    static var backgroundTop: Color { palette.backgroundTop }
    static var card: Color { palette.card }
    static var cardDark: Color { palette.cardDark }
    static var cardElevated: Color { palette.cardRaised }
    static var input: Color { palette.input }
    static var text: Color { palette.text }
    static var textSecondary: Color { palette.textSecondary }
    static var muted: Color { palette.muted }
    static var textTertiary: Color { palette.mutedSecondary }
    static var accent: Color { palette.accent }
    static var accentLight: Color { palette.accentLight }
    static var accentDark: Color { palette.accentDark }
    static var accentDeep: Color { palette.accentDeep }
    static var border: Color { palette.line }
    static var borderStrong: Color { palette.lineStrong }
    static var accentSoft: Color { palette.accent.opacity(0.13) }
    static var glow: Color { palette.accent }
    static var danger: Color { palette.danger }
    static var ok: Color { palette.ok }
}

extension Color {
    /// Цвет из 24-битного значения вида 0xFF3347.
    init(hex: UInt32, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
