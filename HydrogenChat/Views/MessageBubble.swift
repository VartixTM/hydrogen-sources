import SwiftUI
import UIKit

struct MessageBubble: View {
    let message: ChatMessage

    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack(alignment: .top) {
            if isUser { Spacer(minLength: 48) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if isUser {
                    VStack(alignment: .leading, spacing: 6) {
                        if let name = message.attachmentName {
                            Label(name, systemImage: "paperclip")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.secondaryText)
                        }
                        if !message.text.isEmpty {
                            Text(message.text)
                                .font(Theme.bodyFont)
                                .foregroundColor(Theme.assistantText)
                                .textSelection(.enabled)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Theme.userBubble)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.bubbleRadius, style: .continuous))
                } else {
                    if message.text.isEmpty && message.isStreaming {
                        TypingIndicator()
                    } else {
                        MarkdownView(source: message.text)
                            .foregroundColor(Theme.assistantText)
                    }
                    if !message.isStreaming && !message.text.isEmpty {
                        CopyButton(text: message.text)
                    }
                }
            }

            if !isUser { Spacer(minLength: 24) }
        }
        .frame(maxWidth: .infinity)
    }
}

struct CopyButton: View {
    let text: String
    @State private var copied = false

    var body: some View {
        Button {
            UIPasteboard.general.string = text
            copied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
        } label: {
            Label(copied ? "Скопировано" : "Копировать", systemImage: copied ? "checkmark" : "doc.on.doc")
                .font(.system(size: 12))
                .foregroundColor(Theme.secondaryText)
        }
        .buttonStyle(.plain)
    }
}

struct TypingIndicator: View {
    @State private var phase = 0
    private let ticker = Timer.publish(every: 0.35, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Theme.secondaryText)
                    .frame(width: 7, height: 7)
                    .opacity(phase == index ? 1 : 0.3)
            }
        }
        .padding(.vertical, 8)
        .onReceive(ticker) { _ in
            phase = (phase + 1) % 3
        }
        .accessibilityLabel("Ассистент печатает")
    }
}
