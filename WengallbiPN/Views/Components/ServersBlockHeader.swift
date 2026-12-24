import SwiftUI

/// Шапка блока «Серверы» / «Серверы рядом» с компактным окном действий.
struct ServersBlockHeader: View {
    @EnvironmentObject private var appearance: AppearanceStore
    let title: String
    var subtitle: String? = nil
    var showsAll: Bool = false
    var onShowAll: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }

                if showsAll, let onShowAll {
                    Button(action: onShowAll) {
                        HStack(spacing: 3) {
                            Text("Все")
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.accentLight)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Все серверы")
                }
            }

            Spacer(minLength: 8)

            CompactActionWindow()
        }
    }
}
