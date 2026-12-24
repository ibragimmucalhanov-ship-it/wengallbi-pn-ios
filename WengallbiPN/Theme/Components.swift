import SwiftUI

/// Общий фон приложения. Палитра и вариант фона берутся из AppearanceStore,
/// поэтому все экраны перекрашиваются вместе с выбранной темой.
struct WBackground: View {
    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: [Theme.backgroundTop, Theme.background],
                    startPoint: .top,
                    endPoint: .bottom
                )

                switch appearance.backgroundID {
                case .minimal:
                    EmptyView()
                case .glow:
                    glowLayer(size: proxy.size)
                case .grid:
                    gridLayer(size: proxy.size)
                    glowLayer(size: proxy.size)
                case .fog:
                    fogLayer(size: proxy.size)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func glowLayer(size: CGSize) -> some View {
        ZStack {
            RadialGradient(
                colors: [
                    Theme.accent.opacity(0.28),
                    Theme.accent.opacity(0.10),
                    Color.clear
                ],
                center: UnitPoint(x: 0.72, y: -0.05),
                startRadius: 10,
                endRadius: max(size.width, size.height) * 0.62
            )
            RadialGradient(
                colors: [Theme.accent.opacity(0.10), Color.clear],
                center: UnitPoint(x: 0.04, y: 0.98),
                startRadius: 0,
                endRadius: size.width * 0.9
            )
        }
    }

    private func gridLayer(size: CGSize) -> some View {
        Canvas { context, canvasSize in
            let step: CGFloat = 46
            var path = Path()
            var x: CGFloat = 0
            while x <= canvasSize.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: canvasSize.height))
                x += step
            }
            var y: CGFloat = 0
            while y <= canvasSize.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: canvasSize.width, y: y))
                y += step
            }
            context.stroke(path, with: .color(Theme.text.opacity(0.055)), lineWidth: 0.7)
        }
        .frame(width: size.width, height: size.height)
    }

    private func fogLayer(size: CGSize) -> some View {
        ZStack {
            RadialGradient(
                colors: [
                    Theme.accent.opacity(0.34),
                    Theme.accent.opacity(0.12),
                    Color.clear
                ],
                center: UnitPoint(x: 0.70, y: 0.08),
                startRadius: 0,
                endRadius: max(size.width, size.height) * 0.78
            )
            RadialGradient(
                colors: [Theme.accent.opacity(0.22), Color.clear],
                center: UnitPoint(x: 0.0, y: 0.95),
                startRadius: 0,
                endRadius: max(size.width, size.height) * 0.70
            )
        }
    }
}

private struct WCardModifier: ViewModifier {
    let radius: CGFloat
    let padding: CGFloat
    let borderColor: Color
    let fillColor: Color

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fillColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
            )
    }
}

extension View {
    /// Карточка в стиле приложения.
    func wCard(
        radius: CGFloat = 22,
        padding: CGFloat = 16,
        borderColor: Color = Theme.border,
        fillColor: Color = Theme.card
    ) -> some View {
        modifier(WCardModifier(radius: radius, padding: padding, borderColor: borderColor, fillColor: fillColor))
    }
}

/// Основная красная кнопка.
struct WPrimaryButton: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let title: String
    var systemImage: String? = nil
    var isLoading: Bool = false
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(Color.white)
                        .controlSize(.small)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Theme.accent, Theme.accentDark],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.borderStrong, lineWidth: 1)
            )
            .shadow(color: Theme.accent.opacity(isLoading ? 0.10 : 0.25), radius: 16, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(isLoading || !isEnabled)
        .opacity((isLoading || !isEnabled) ? 0.55 : 1)
    }
}

/// Второстепенная кнопка-карточка.
struct WSecondaryButton: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let title: String
    var systemImage: String? = nil
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.cardElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }
}

/// Круглая иконка-кнопка для шапки.
struct WIconButton: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let systemImage: String
    var size: CGFloat = 38
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: size, height: size)
                .background(Circle().fill(Theme.card))
                .overlay(Circle().strokeBorder(Theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// Пилюля статуса защиты.
struct StatusPill: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let title: String
    let isProtected: Bool

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(isProtected ? Theme.accent : Theme.textSecondary)
                .frame(width: 5, height: 5)
                .shadow(color: isProtected ? Theme.accent.opacity(0.8) : Color.clear, radius: 6)
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(isProtected ? Theme.accentLight : Theme.textSecondary)
        }
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(Capsule().fill(isProtected ? Theme.accentSoft : Theme.card))
        .overlay(
            Capsule()
                .strokeBorder(isProtected ? Theme.accent.opacity(0.28) : Theme.border, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}
