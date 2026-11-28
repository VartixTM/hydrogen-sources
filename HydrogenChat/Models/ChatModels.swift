import Foundation

/// Элемент списка чатов (drawer и настройки).
struct ChatSummary: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    let updatedAt: Date
}

/// Сообщение в файле чата.
struct StoredMessage: Codable {
    var role: String
    var text: String
    var attachmentName: String?
    var attachmentContent: String?
}

/// Полный чат: один файл на диске.
struct ChatDetail: Codable {
    let id: String
    let title: String
    let messages: [StoredMessage]
    let updatedAt: Date
}
