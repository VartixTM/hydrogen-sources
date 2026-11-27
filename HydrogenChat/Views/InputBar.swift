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
            TextField("Сообщение", text: $text, axis: .vertical)
                .font(Theme.uiFont)
                .lineLimit(1...6)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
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
