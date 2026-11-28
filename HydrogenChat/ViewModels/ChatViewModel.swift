import Foundation
import SwiftUI

@MainActor
final class ChatViewModel: ObservableObject {
    @Published private(set) var messages: [ChatMessage] = []
    @Published private(set) var isGenerating = false
    @Published var errorMessage: String?
    @Published var mode: APIMode {
        didSet { UserDefaults.standard.set(mode == .proxy ? "proxy" : "direct", forKey: Self.modeKey) }
    }

    private static let modeKey = "api_mode"
    private var streamTask: Task<Void, Never>?

    init() {
        let stored = UserDefaults.standard.string(forKey: Self.modeKey)
        mode = stored == "direct" ? .direct : .proxy
    }

    func send(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isGenerating else { return }

        messages.append(ChatMessage(role: .user, text: text))
        messages.append(ChatMessage(role: .assistant, text: "", isStreaming: true))
        isGenerating = true

        let service = OpenRouterService(client: APIClient(mode: mode))
        // История без пустого ассистентского placeholder'а.
        let history = messages.dropLast()

        streamTask = Task {
            do {
                for try await token in service.streamReply(history: Array(history)) {
                    appendToAssistant(token)
                }
                finishAssistant()
            } catch {
                // Остановка пользователем не ошибка, алерт не показываем.
                let cancelled = Task.isCancelled
                    || error is CancellationError
                    || (error as? URLError)?.code == .cancelled
                if !cancelled {
                    errorMessage = APIClient.map(error).errorDescription
                }
                removeEmptyAssistantPlaceholder()
                finishAssistant()
            }
        }
    }

    func stop() {
        streamTask?.cancel()
        finishAssistant()
    }

    func clear() {
        stop()
        messages.removeAll()
    }

    private func appendToAssistant(_ token: String) {
        guard let index = messages.indices.last, messages[index].role == .assistant else { return }
        messages[index].text += token
    }

    private func finishAssistant() {
        if let index = messages.indices.last, messages[index].role == .assistant {
            messages[index].isStreaming = false
        }
        isGenerating = false
        streamTask = nil
    }

    private func removeEmptyAssistantPlaceholder() {
        if let last = messages.last, last.role == .assistant, last.text.isEmpty {
            messages.removeLast()
        }
    }
}
