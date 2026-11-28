import Foundation

/// Ошибки, которые показываются пользователю.
enum APIError: LocalizedError {
    case noNetwork
    case timeout
    case rateLimited
    case invalidResponse
    case unauthorized(String)
    case message(String)

    var errorDescription: String? {
        switch self {
        case .noNetwork: return "Нет подключения к интернету."
        case .timeout: return "Превышено время ожидания."
        case .rateLimited: return "Слишком много запросов. Попробуйте позже."
        case .invalidResponse: return "Некорректный ответ сервера."
        case .unauthorized(let text): return text
        case .message(let text): return text
        }
    }
}

/// Все запросы к серверу Vercel: аккаунты, чаты, стриминг ответа.
enum Backend {
    static let baseURL = "https://hydrogen-sources-proxy.vercel.app"
    static let confirmPhrase = "I'm sure, I'm deleting all chat histories!"

    // MARK: Аккаунт

    static func register(username: String, password: String) async throws -> AuthResponse {
        try await send("POST", "/api/auth/register", body: ["username": username, "password": password], auth: false)
    }

    static func login(username: String, password: String) async throws -> AuthResponse {
        try await send("POST", "/api/auth/login", body: ["username": username, "password": password], auth: false)
    }

    static func logout() async throws {
        let _: OKResponse = try await send("POST", "/api/auth/logout")
    }

    static func me() async throws -> MeResponse {
        try await send("GET", "/api/auth/me")
    }

    // MARK: Чаты

    static func listChats() async throws -> [ChatSummary] {
        try await send("GET", "/api/chats")
    }

    static func getChat(id: String) async throws -> ChatDetail {
        try await send("GET", "/api/chats", query: [URLQueryItem(name: "id", value: id)])
    }

    static func saveChat(id: String, title: String, messages: [StoredMessage]) async throws {
        let _: OKResponse = try await send(
            "PUT",
            "/api/chats",
            query: [URLQueryItem(name: "id", value: id)],
            body: SaveChatBody(title: title, messages: messages)
        )
    }

    static func deleteChat(id: String) async throws {
        let _: OKResponse = try await send("DELETE", "/api/chats", query: [URLQueryItem(name: "id", value: id)])
    }

    static func deleteAllChats() async throws {
        let _: OKResponse = try await send("DELETE", "/api/chats", body: ["confirm": confirmPhrase])
    }

    // MARK: Запрос к модели

    /// Готовит POST /api/chat. Ответ приходит потоком SSE.
    static func chatRequest(body: Data) throws -> URLRequest {
        var request = try baseRequest("POST", "/api/chat")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.httpBody = body
        request.timeoutInterval = 120
        return request
    }

    static func validateStatus(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        switch http.statusCode {
        case 200..<300: return
        case 401: throw APIError.unauthorized("Сессия истекла. Войдите снова.")
        case 429: throw APIError.rateLimited
        default: throw APIError.message("Ошибка сервера (\(http.statusCode)).")
        }
    }

    static func mapError(_ error: Error) -> Error {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost: return APIError.noNetwork
            case .timedOut: return APIError.timeout
            default: return APIError.message("Сеть недоступна: \(urlError.localizedDescription)")
            }
        }
        return error
    }

    // MARK: Внутреннее

    private static func baseRequest(_ method: String, _ path: String, auth: Bool = true) throws -> URLRequest {
        guard let password = EmbeddedSecrets.proxyPassword else {
            throw APIError.message("Пароль приложения не вшит в сборку. Проверьте секрет PROXY_PASSWORD в GitHub.")
        }
        guard let url = URL(string: baseURL + path) else { throw APIError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 60
        request.setValue(password, forHTTPHeaderField: "X-Proxy-Password")
        if auth, let token = KeychainManager.read(.sessionToken) {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private static func send<T: Decodable>(
        _ method: String,
        _ path: String,
        query: [URLQueryItem] = [],
        body: (any Encodable)? = nil,
        auth: Bool = true
    ) async throws -> T {
        var request = try baseRequest(method, path, auth: auth)
        if !query.isEmpty, let url = request.url {
            var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            components?.queryItems = query
            if let withQuery = components?.url { request.url = withQuery }
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(AnyEncodable(body))
        }

        let result: (Data, URLResponse)
        do {
            result = try await URLSession.shared.data(for: request)
        } catch {
            throw mapError(error)
        }
        let (data, response) = result

        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let serverMessage = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
            switch http.statusCode {
            case 401: throw APIError.unauthorized(serverMessage ?? "Нужно войти в аккаунт.")
            case 429: throw APIError.rateLimited
            default: throw APIError.message(serverMessage ?? "Ошибка сервера (\(http.statusCode)).")
            }
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.invalidResponse
        }
    }

    private struct ErrorBody: Decodable {
        let error: String?
    }
}

/// Обёртка, чтобы кодировать любой Encodable через JSONEncoder.
private struct AnyEncodable: Encodable {
    let value: any Encodable

    init(_ value: any Encodable) {
        self.value = value
    }

    func encode(to encoder: Encoder) throws {
        try value.encode(to: encoder)
    }
}
