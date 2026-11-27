import SwiftUI

struct InputBar: View {
    @Binding var text: String
    let isGenerating: Bool
    let onSend: () -> Void
    let onStop: () -> Void

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isGenerating
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            // TextEditor вместо TextField(axis:) — последний доступен только с iOS 16.
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Сообщение")
                        .font(Theme.uiFont)
                        .foregroundColor(Theme.secondaryText)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $text)
                    .font(Theme.uiFont)
                    .frame(minHeight: 44, maxHeight: 130)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.clear)
            }
            .background(Theme.inputBackground)
                .clipShape(RoundedRectangle(cornerRadius: Theme.inputRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.inputRadius, style: .continuous)
                        .stroke(Theme.border, lineWidth: 1)
                )

            Button(action: isGenerating ? onStop : onSend) {
                Image(systemName: isGenerating ? "stop.fill" : "arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle().fill(isGenerating || canSend ? Theme.accent : Theme.secondaryText.opacity(0.4))
                    )
            }
            .disabled(!isGenerating && !canSend)
            .accessibilityLabel(isGenerating ? "Остановить" : "Отправить")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Theme.background)
    }
}
