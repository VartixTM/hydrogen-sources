import SwiftUI

/// Карточка ввода «Ask Hydrogen» из макета: вложение слева, отправка справа.
struct InputBar: View {
    @Binding var text: String
    let isGenerating: Bool
    let onSend: () -> Void
    let onStop: () -> Void
    let onAttach: () -> Void

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isGenerating
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // TextEditor, а не TextField(axis:): последний доступен только с iOS 16.
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Ask Hydrogen")
                        .font(Theme.uiFont)
                        .foregroundColor(Theme.placeholder)
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $text)
                    .font(Theme.uiFont)
                    .foregroundColor(Theme.iconDefault)
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                    .background(Color.clear)
            }
            .frame(minHeight: 56, maxHeight: 130)

            HStack {
                Button(action: onAttach) {
                    Image(systemName: "doc.badge.plus")
                        .font(.system(size: 18))
                        .foregroundColor(Theme.iconDefault)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .disabled(isGenerating)

                Spacer()

                Button(action: isGenerating ? onStop : onSend) {
                    Image(systemName: isGenerating ? "stop.fill" : "arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(canSend || isGenerating ? Color.white : Theme.disabledIcon)
                        .frame(width: 32, height: 32)
                        .background(
                            Circle().fill(canSend || isGenerating ? Theme.iconDefault : Theme.disabledFill)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canSend && !isGenerating)
                .accessibilityLabel(isGenerating ? "Остановить" : "Отправить")
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: Theme.inputRadius, style: .continuous)
                .fill(Theme.inputBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.inputRadius, style: .continuous)
                .stroke(Theme.border, lineWidth: 1)
        )
    }
}
