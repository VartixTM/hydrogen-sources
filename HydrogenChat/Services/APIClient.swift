import Foundation

/// Режим работы с сетью.
enum APIMode {
    /// Рекомендуется. Запросы идут на прокси (Vercel). Ключа OpenRouter в приложении нет.
    case proxy
    /// Запросы идут напрямую в OpenRouter. Ключ берётся из Keychain.
    case direct
}

/// Ошибки, которые показываются пользователю в алерте.
enum APIError: LocalizedError {
    case noNetwork
    case unauthorized
    case rateLimited
    case timeout
    case server(Int)
    case missingCredentials
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .noNetwork: return "Нет подключения к интернету."
        case .unauthorized: return "Доступ отклонён (401). Проверьте пароль или ключ."
        case .rateLimited: return "Слишком много запросов (429). Попробуйте позже."
        case .timeout: return "Превышено время ожидания ответа."
        case .server(let code): return "Ошибка сервера (\(code))."
        case .missingCredentials: return "Не задан пароль прокси или ключ OpenRouter."
        case .invalidResponse: return "Некорректный ответ сервера."
        }
    }
}

/// Абстракция сетевого клиента: direct (ключ из Keychain) или proxy (без ключа).
struct APIClient {
    /// Адрес эндпоинта прокси на Vercel. Пароль вводится в приложении (Настройки), в коде его нет.
    static let proxyURL = URL(string: "https://hydrogen-sources-proxy.vercel.app/api/chat")!
    static let openRouterURL = URL(string: "https://openrouter.ai/api/v1/chat/completions")!

    var mode: APIMode = .proxy

    /// Собирает запрос к прокси или к OpenRouter. Секреты берутся только из Keychain.
    func makeRequest(body: Data) throws -> URLRequest {
        var request: URLRequest
        switch mode {
        case .proxy:
            // Сначала пароль, вшитый в сборку через CI. Если его нет, берём из Keychain (введён в настройках).
            guard let password = EmbeddedSecrets.proxyPassword ?? KeychainManager.read(.proxyPassword),
                  !password.isEmpty else {
                throw APIError.missingCredentials
            }
            request = URLRequest(url: APIClient.proxyURL)
            request.setValue(password, forHTTPHeaderField: "X-Proxy-Password")
        case .direct:
            guard let key = KeychainManager.read(.openRouterKey), !key.isEmpty else {
                throw APIError.missingCredentials
            }
            request = URLRequest(url: APIClient.openRouterURL)
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            request.setValue("https://github.com/VartixTM/hydrogen-sources", forHTTPHeaderField: "HTTP-Referer")
            request.setValue("HydrogenChat", forHTTPHeaderField: "X-Title")
        }
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.httpBody = body
        request.timeoutInterval = 60
        return request
    }

    /// Проверяет HTTP-статус и превращает его в APIError.
    static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        switch http.statusCode {
        case 200..<300: return
        case 401: throw APIError.unauthorized
        case 429: throw APIError.rateLimited
        default: throw APIError.server(http.statusCode)
        }
    }

    /// Маппинг системных ошибок URLSession в APIError.
    static func map(_ error: Error) -> APIError {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost: return .noNetwork
            case .timedOut: return .timeout
            default: return .server(urlError.errorCode)
            }
        }
        if let apiError = error as? APIError { return apiError }
        return .invalidResponse
    }
}
