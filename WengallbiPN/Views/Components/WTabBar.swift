import SwiftUI

/// Нижняя таб-панель в стиле макета: тёмная «капсула» с красным акцентом.
struct WTabBar: View {
    @Binding var selection: AppTab
    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    selection = tab
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if selection == tab {
                                Circle()
                                    .fill(Theme.accent.opacity(0.17))
                                    .frame(width: 30, height: 30)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Theme.accent.opacity(0.20), lineWidth: 1)
                                    )
                            }
                            Image(systemName: selection == tab ? tab.selectedIcon : tab.icon)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(selection == tab ? Theme.accentLight : Theme.textTertiary)
                                .frame(width: 30, height: 30)
                        }
                        Text(tab.title)
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(selection == tab ? Theme.accentLight : Theme.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(selection == tab ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Theme.card.opacity(0.72))
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 20, x: 0, y: 12)
    }
}
