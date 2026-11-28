import Foundation

/// Сообщение в интерфейсе. Файл, если был приложен, хранится отдельно от текста.
struct ChatMessage: Identifiable, Equatable {
    enum Role: String {
        case user
        case assistant
    }

    let id = UUID()
    let role: Role
    var text: String
    var attachmentName: String?
    var attachmentContent: String?
    var isStreaming: Bool = false

    /// Текст, который уходит в модель: сообщение плюс содержимое файла.
    var promptContent: String {
        guard let name = attachmentName, let content = attachmentContent else { return text }
        return "\(text)\n\nФайл: \(name)\n```\n\(content)\n```"
    }
}
