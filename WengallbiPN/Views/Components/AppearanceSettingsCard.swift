import SwiftUI

/// Выбор темы и фона в «Профиле». Значения сразу применяются ко всему
/// приложению и сохраняются в UserDefaults.
struct AppearanceSettingsCard: View {
    @EnvironmentObject private var appearance: AppearanceStore

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 7) {
                Image(systemName: "paintbrush.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.accent)
                Text("ОФОРМЛЕНИЕ")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(Theme.textSecondary)
            }

            Text("ТЕМА")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .tracking(1.0)
                .foregroundStyle(Theme.textTertiary)

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(ThemeCatalog.palettes, id: \.id) { palette in
                    Button {
                        appearance.selectTheme(palette.id)
                    } label: {
                        AppearanceThemeTile(
                            palette: palette,
                            isSelected: appearance.themeID == palette.id
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Тема \(palette.name)")
                    .accessibilityAddTraits(appearance.themeID == palette.id ? [.isSelected] : [])
                }
            }

            Text("ФОН")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .tracking(1.0)
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 2)

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(AppBackgroundID.allCases) { background in
                    Button {
                        appearance.selectBackground(background)
                    } label: {
                        AppearanceBackdropTile(
                            background: background,
                            isSelected: appearance.backgroundID == background,
                            palette: appearance.palette
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Фон \(background.title)")
                    .accessibilityAddTraits(appearance.backgroundID == background ? [.isSelected] : [])
                }
            }

            Text("Сейчас: \(appearance.selectionDescription)")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 2)
        }
        .wCard(radius: 22, padding: 16)
    }
}

private struct AppearanceThemeTile: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let palette: ThemePalette
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [palette.cardRaised, palette.cardDark],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .padding(5)

                HStack(spacing: 4) {
                    Circle()
                        .fill(palette.accent)
                        .frame(width: 7, height: 7)
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(palette.text.opacity(0.65))
                        .frame(width: 22, height: 2)
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(palette.text.opacity(0.35))
                        .frame(width: 14, height: 2)
                }
                .padding(.leading, 11)
                .padding(.top, 13)
            }
            .frame(height: 40)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [palette.backgroundTop, palette.background],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(palette.line, lineWidth: 1)
            )

            HStack(spacing: 5) {
                Text(palette.name)
                    .font(.system(size: 10.5, weight: isSelected ? .bold : .semibold, design: .rounded))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.accent)
                }
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [palette.backgroundTop, palette.background],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isSelected ? palette.accent : palette.line,
                    lineWidth: isSelected ? 1.6 : 1
                )
        )
    }
}

private struct AppearanceBackdropTile: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let background: AppBackgroundID
    let isSelected: Bool
    let palette: ThemePalette

    var body: some View {
        HStack(spacing: 6) {
            BackdropPreview(background: background, palette: palette)

            Text(background.title)
                .font(.system(size: 11, weight: isSelected ? .bold : .semibold, design: .rounded))
                .foregroundStyle(isSelected ? Theme.text : Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 0)

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 48)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.cardDark)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isSelected ? Theme.accent : Theme.border, lineWidth: isSelected ? 1.4 : 1)
        )
    }
}

private struct BackdropPreview: View {
    let background: AppBackgroundID
    let palette: ThemePalette

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [palette.backgroundTop, palette.background],
                startPoint: .top,
                endPoint: .bottom
            )

            switch background {
            case .minimal:
                EmptyView()
            case .glow:
                RadialGradient(
                    colors: [palette.accent.opacity(0.60), Color.clear],
                    center: UnitPoint(x: 0.65, y: 0.15),
                    startRadius: 0,
                    endRadius: 42
                )
            case .fog:
                ZStack {
                    RadialGradient(
                        colors: [palette.accent.opacity(0.65), Color.clear],
                        center: UnitPoint(x: 0.70, y: 0.20),
                        startRadius: 0,
                        endRadius: 48
                    )
                    RadialGradient(
                        colors: [palette.accent.opacity(0.45), Color.clear],
                        center: UnitPoint(x: 0.10, y: 0.95),
                        startRadius: 0,
                        endRadius: 42
                    )
                }
            case .grid:
                ZStack {
                    Canvas { context, size in
                        var path = Path()
                        var x: CGFloat = 0
                        while x <= size.width {
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: size.height))
                            x += 10
                        }
                        var y: CGFloat = 0
                        while y <= size.height {
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: size.width, y: y))
                            y += 10
                        }
                        context.stroke(
                            path,
                            with: .color(palette.text.opacity(0.18)),
                            lineWidth: 0.6
                        )
                    }
                    RadialGradient(
                        colors: [palette.accent.opacity(0.45), Color.clear],
                        center: UnitPoint(x: 0.70, y: 0.10),
                        startRadius: 0,
                        endRadius: 42
                    )
                }
            }
        }
        .frame(width: 44, height: 34)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(palette.line, lineWidth: 1)
        )
    }
}
