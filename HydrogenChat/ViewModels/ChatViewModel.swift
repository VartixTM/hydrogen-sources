import Foundation

/// Чаты: список, открытие, отправка сообщений и сохранение в файлы на iPhone.
@MainActor
final class ChatViewModel: ObservableObject {
    @Published private(set) var chats: [ChatSummary] = []
    @Published private(set) var messages: [ChatMessage] = []
    @Published private(set) var currentChatID: String?
    @Published private(set) var isGenerating = false
    @Published var pendingAttachment: Attachment?
    @Published var errorMessage: String?

    private var streamTask: Task<Void, Never>?

    // MARK: Список и навигация

    func loadChats() {
        chats = ChatStore.list()
    }

    func newChat() {
        stop()
        currentChatID = nil
        messages = []
        pendingAttachment = nil
    }

    func open(_ summary: ChatSummary) {
        stop()
        do {
            let detail = try ChatStore.load(id: summary.id)
            currentChatID = detail.id
            messages = detail.messages.map { stored in
                ChatMessage(
                    role: ChatMessage.Role(rawValue: stored.role) ?? .user,
                    text: stored.text,
                    attachmentName: stored.attachmentName,
                    attachmentContent: stored.attachmentContent
                )
            }
            pendingAttachment = nil
        } catch {
            report(error)
        }
    }

    func delete(_ summary: ChatSummary) {
        ChatStore.delete(id: summary.id)
        if currentChatID == summary.id { newChat() }
        loadChats()
    }

    /// Удаляет все чаты (после подтверждения фразой в Настройках).
    func deleteAll() {
        stop()
        ChatStore.deleteAll()
        newChat()
        loadChats()
    }

    // MARK: Отправка

    func send(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isGenerating, !(text.isEmpty && pendingAttachment == nil) else { return }

        let attachment = pendingAttachment
        pendingAttachment = nil

        let chatID = currentChatID ?? UUID().uuidString
        currentChatID = chatID

        messages.append(ChatMessage(
            role: .user,
            text: text,
            attachmentName: attachment?.name,
            attachmentContent: attachment?.content
        ))
        messages.append(ChatMessage(role: .assistant, text: "", isStreaming: true))
        isGenerating = true

        let history = Array(messages.dropLast())
        let service = OpenRouterService()

        streamTask = Task {
            do {
                for try await token in service.streamReply(history: history) {
                    // Если пользователь уже открыл другой чат, ответ сюда не дописываем.
                    guard currentChatID == chatID else { break }
                    appendToAssistant(token)
                }
            } catch {
                if !Self.isCancellation(error), currentChatID == chatID {
                    report(error)
                }
            }

            guard currentChatID == chatID else { return }
            removeEmptyAssistantPlaceholder()
            finishAssistant()
            persist(chatID: chatID)
        }
    }

    func stop() {
        streamTask?.cancel()
        streamTask = nil
        isGenerating = false
    }

    // MARK: Внутреннее

    private func appendToAssistant(_ token: String) {
        guard let index = messages.indices.last, messages[index].role == .assistant else { return }
        messages[index].text += token
    }

    private func finishAssistant() {
        if let index = messages.indices.last, messages[index].role == .assistant {
            messages[index].isStreaming = false
        }
        isGenerating = false
    }

    private func removeEmptyAssistantPlaceholder() {
        if let last = messages.last, last.role == .assistant, last.text.isEmpty {
            messages.removeLast()
        }
    }

    private func persist(chatID: String) {
        let stored = messages
            .filter { !$0.isStreaming }
            .map {
                StoredMessage(
                    role: $0.role.rawValue,
                    text: $0.text,
                    attachmentName: $0.attachmentName,
                    attachmentContent: $0.attachmentContent
                )
            }
        guard !stored.isEmpty else { return }

        let detail = ChatDetail(id: chatID, title: makeTitle(), messages: stored, updatedAt: Date())
        do {
            try ChatStore.save(detail)
            loadChats()
        } catch {
            report(error)
        }
    }

    private func makeTitle() -> String {
        guard let first = messages.first(where: { $0.role == .user }) else { return "Новый чат" }
        let source = first.text.isEmpty ? (first.attachmentName ?? "Чат") : first.text
        return String(source.prefix(40))
    }

    private func report(_ error: Error) {
        errorMessage = error.localizedDescription
    }

    private static func isCancellation(_ error: Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }
}
