import SwiftUI
import Foundation

struct ActivationSheet: View {
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var appearance: AppearanceStore
    @Environment(\.dismiss) private var dismiss

    @State private var input = ""
    @State private var isSubmitting = false
    @State private var errorMessage: String?
    @FocusState private var isInputFocused: Bool

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isLink: Bool {
        let lower = trimmedInput.lowercased()
        return lower.hasPrefix("http://") || lower.hasPrefix("https://")
    }

    private var submitTitle: String {
        isLink ? "Загрузить подписку" : "Активировать ключ"
    }

    private var canSubmit: Bool {
        !trimmedInput.isEmpty && !isSubmitting
    }

    var body: some View {
        ZStack {
            WBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header

                    infoCard

                    inputBlock

                    if let errorMessage {
                        errorCard(errorMessage)
                    }

                    if store.hasSubscription {
                        Text("Новая подписка заменит текущую: ключ, ссылка и список серверов будут перезаписаны.")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    WPrimaryButton(
                        title: submitTitle,
                        systemImage: isLink ? "arrow.down.circle.fill" : "key.fill",
                        isLoading: isSubmitting
                    ) {
                        submitIfPossible()
                    }
                    .disabled(!canSubmit)
                    .padding(.top, 2)

                    Spacer(minLength: 12)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .presentationDragIndicator(.hidden)
        .interactiveDismissDisabled(isSubmitting)
        .preferredColorScheme(.dark)
        .onAppear {
            isInputFocused = true
        }
    }

    // MARK: - Части экрана

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Активация")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)
                Text("Ключ или прямая ссылка на подписку")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }

            Spacer(minLength: 8)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().strokeBorder(Theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting)
            .accessibilityLabel("Закрыть")
        }
        .padding(.top, 18)
    }

    private var infoCard: some View {
        HStack(alignment: .top, spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.accentSoft)
                    .frame(width: 40, height: 40)
                Image(systemName: "key.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }

            Text("Введите ключ активации WGL-XXXXX-XXXXX-XXXXX-XXXXX или вставьте ссылку на подписку, начинающуюся с http:// или https://. Ключ активируется на wengallbi.pro, после чего приложение загрузит серверы.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .wCard(radius: 20, padding: 14)
    }

    private var inputBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("КЛЮЧ ИЛИ ССЫЛКА")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.3)
                .foregroundStyle(Theme.textTertiary)

            TextField("WGL-XXXXX-XXXXX-XXXXX-XXXXX", text: $input)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.text)
                .tint(Theme.accent)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.asciiCapable)
                .submitLabel(.go)
                .focused($isInputFocused)
                .onSubmit {
                    submitIfPossible()
                }
                .disabled(isSubmitting)
                .padding(.horizontal, 14)
                .frame(minHeight: 52)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Theme.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            errorMessage == nil ? Theme.borderStrong : Theme.accent.opacity(0.50),
                            lineWidth: 1
                        )
                )

            Text("Пример ключа: WGL-XXXXX-XXXXX-XXXXX-XXXXX. Для прямой ссылки серверы загружаются сразу, без обращения к API активации.")
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func errorCard(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.accentLight)
            Text(message)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.accent.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Theme.accent.opacity(0.22), lineWidth: 1)
        )
    }

    // MARK: - Отправка

    private func submitIfPossible() {
        guard canSubmit else { return }
        isInputFocused = false
        errorMessage = nil
        isSubmitting = true
        let value = trimmedInput
        Task { @MainActor in
            do {
                try await store.activate(input: value)
                isSubmitting = false
                dismiss()
            } catch {
                isSubmitting = false
                if let wengallbiError = error as? WengallbiError {
                    errorMessage = wengallbiError.errorDescription ?? "Неизвестная ошибка."
                } else {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}
