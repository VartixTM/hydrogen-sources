import Foundation

/// Чаты хранятся на iPhone: по одному JSON-файлу на чат в папке Documents/Chats.
/// Папка видна в приложении «Файлы» (UIFileSharingEnabled), чаты можно копировать и переносить.
enum ChatStore {
    static let confirmPhrase = "I'm sure, I'm deleting all chat histories!"

    enum StoreError: LocalizedError {
        case notFound

        var errorDescription: String? {
            switch self {
            case .notFound: return "Чат не найден."
            }
        }
    }

    private static var directory: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = documents.appendingPathComponent("Chats", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func fileURL(for id: String) -> URL {
        directory.appendingPathComponent("\(id).json")
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    /// Список чатов, новые сверху.
    static func list() -> [ChatSummary] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return urls
            .filter { $0.pathExtension == "json" }
            .compactMap { url -> ChatSummary? in
                guard let data = try? Data(contentsOf: url),
                      let detail = try? decoder.decode(ChatDetail.self, from: data) else { return nil }
                return ChatSummary(id: detail.id, title: detail.title, updatedAt: detail.updatedAt)
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    static func load(id: String) throws -> ChatDetail {
        guard let data = try? Data(contentsOf: fileURL(for: id)) else { throw StoreError.notFound }
        return try decoder.decode(ChatDetail.self, from: data)
    }

    static func save(_ detail: ChatDetail) throws {
        let data = try encoder.encode(detail)
        try data.write(to: fileURL(for: detail.id), options: .atomic)
    }

    static func delete(id: String) {
        try? FileManager.default.removeItem(at: fileURL(for: id))
    }

    static func deleteAll() {
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for url in urls where url.pathExtension == "json" {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
