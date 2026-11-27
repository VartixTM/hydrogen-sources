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
                    Text(MarkdownParser.attributed(text))
                        .font(Theme.bodyFont)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .code(let language, let body):
                    CodeBlockView(language: language, code: body)
                }
            }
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
