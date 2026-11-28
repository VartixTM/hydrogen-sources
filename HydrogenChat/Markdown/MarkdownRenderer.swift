import SwiftUI
import UIKit

/// Лёгкий Markdown-рендерер: разбивает текст на блоки кода и текстовые блоки.
/// Текст превращается в AttributedString (жирный, курсив, инлайн-код, списки),
/// блоки кода — отдельные вью с языком и кнопкой копирования.
enum MarkdownBlock: Equatable {
    case text(String)
    case code(language: String, body: String)
}

enum MarkdownParser {
    static func parse(_ source: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        var textBuffer: [String] = []
        var codeBuffer: [String] = []
        var codeLanguage = ""
        var inCode = false

        for line in source.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                if inCode {
                    blocks.append(.code(language: codeLanguage, body: codeBuffer.joined(separator: "\n")))
                    codeBuffer.removeAll()
                    codeLanguage = ""
                    inCode = false
                } else {
                    if !textBuffer.isEmpty {
                        blocks.append(.text(textBuffer.joined(separator: "\n")))
                        textBuffer.removeAll()
                    }
                    codeLanguage = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                    inCode = true
                }
            } else if inCode {
                codeBuffer.append(line)
            } else {
                textBuffer.append(line)
            }
        }

        // Незакрытый блок кода во время стриминга тоже показываем как код.
        if inCode {
            blocks.append(.code(language: codeLanguage, body: codeBuffer.joined(separator: "\n")))
        } else if !textBuffer.isEmpty {
            blocks.append(.text(textBuffer.joined(separator: "\n")))
        }
        return blocks
    }

    /// Инлайн-Markdown (bold, italic, `code`) в AttributedString.
    static func attributed(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

struct MarkdownView: View {
    let source: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(MarkdownParser.parse(source).enumerated()), id: \.offset) { _, block in
                switch block {
                case .text(let text):
                    TextBlockView(text: text)
                case .code(let language, let body):
                    CodeBlockView(language: language, code: body)
                }
            }
        }
    }
}

/// Текстовый блок построчно: заголовки (#), списки (- / *), цитаты (>), остальное как абзац.
struct TextBlockView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, raw in
                line(raw)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func line(_ raw: String) -> some View {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty {
            Color.clear.frame(height: 6)
        } else if trimmed.hasPrefix("#") {
            let title = String(trimmed.drop(while: { $0 == "#" })).trimmingCharacters(in: .whitespaces)
            Text(MarkdownParser.attributed(title))
                .font(.system(size: 20, weight: .bold, design: .serif))
                .textSelection(.enabled)
        } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("•").font(Theme.bodyFont)
                Text(MarkdownParser.attributed(String(trimmed.dropFirst(2))))
                    .font(Theme.bodyFont)
                    .textSelection(.enabled)
            }
        } else if trimmed.hasPrefix(">") {
            HStack(alignment: .top, spacing: 10) {
                Rectangle().fill(Theme.border).frame(width: 3)
                Text(MarkdownParser.attributed(String(trimmed.dropFirst()).trimmingCharacters(in: .whitespaces)))
                    .font(Theme.bodyFont)
                    .foregroundColor(Theme.secondaryText)
                    .textSelection(.enabled)
            }
        } else {
            Text(MarkdownParser.attributed(raw))
                .font(Theme.bodyFont)
                .textSelection(.enabled)
        }
    }
}

struct CodeBlockView: View {
    let language: String
    let code: String
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language.isEmpty ? "code" : language)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(Theme.secondaryText)
                Spacer()
                Button {
                    UIPasteboard.general.string = code
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                } label: {
                    Label(copied ? "Скопировано" : "Копировать", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 12))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Theme.codeHeader)

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(Theme.codeFont)
                    .foregroundColor(Theme.codeText)
                    .textSelection(.enabled)
                    .padding(12)
            }
            .background(Theme.codeBackground)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.border, lineWidth: 1)
        )
    }
}
