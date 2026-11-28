import Foundation

/// Стриминг ответа модели через /api/chat на Vercel (SSE от OpenRouter).
struct OpenRouterService {
    static let model = "nvidia/nemotron-3.5-super-vl:free"

    private struct Message: Encodable {
        let role: String
        let content: String
    }

    private struct RequestBody: Encodable {
        let model: String
        let messages: [Message]
        let stream: Bool
    }

    private struct StreamChunk: Decodable {
        struct Choice: Decodable {
            struct Delta: Decodable {
                let content: String?
            }
            let delta: Delta?
        }
        let choices: [Choice]?
    }

    /// Отправляет историю и отдаёт куски текста по мере прихода.
    func streamReply(history: [ChatMessage]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    var messages = [Message(role: "system", content: SystemPrompt.text)]
                    messages += history.map { Message(role: $0.role.rawValue, content: $0.promptContent) }

                    let data = try JSONEncoder().encode(RequestBody(model: Self.model, messages: messages, stream: true))
                    let request = try Backend.chatRequest(body: data)

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    try Backend.validateStatus(response)

                    for try await line in bytes.lines {
                        try Task.checkCancellation()
                        guard line.hasPrefix("data: ") else { continue }
                        let payload = String(line.dropFirst(6))
                        if payload == "[DONE]" { break }
                        guard let json = payload.data(using: .utf8),
                              let chunk = try? JSONDecoder().decode(StreamChunk.self, from: json),
                              let token = chunk.choices?.first?.delta?.content,
                              !token.isEmpty else { continue }
                        continuation.yield(token)
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: Backend.mapError(error))
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
