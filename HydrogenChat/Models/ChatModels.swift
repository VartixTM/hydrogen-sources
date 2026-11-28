import Foundation

/// Ответ /api/auth/login и /api/auth/register.
struct AuthResponse: Decodable {
    let token: String
    let username: String
}

/// Ответ /api/auth/me.
struct MeResponse: Decodable {
    let username: String
}

/// Элемент списка чатов (drawer и вкладка).
struct ChatSummary: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    let updatedAt: String
}

/// Сообщение в том виде, как оно хранится на сервере.
struct StoredMessage: Codable {
    var role: String
    var text: String
    var attachmentName: String?
    var attachmentContent: String?
}

/// Полный чат с сообщениями.
struct ChatDetail: Codable {
    let id: String
    let title: String
    let messages: [StoredMessage]
}

/// Тело PUT /api/chats.
struct SaveChatBody: Encodable {
    let title: String
    let messages: [StoredMessage]
}

/// Простой ответ {"ok": true}.
struct OKResponse: Decodable {
    let ok: Bool
}
