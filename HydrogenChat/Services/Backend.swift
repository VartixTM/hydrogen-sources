import Foundation

/// Ошибки, которые показываются пользователю.
enum APIError: LocalizedError {
    case noNetwork
    case timeout
    case rateLimited
    case invalidResponse
    case message(String)

    var errorDescription: String? {
        switch self {
        case .noNetwork: return "Нет подключения к интернету."
        case .timeout: return "Превышено время ожидания."
        case .rateLimited: return "Слишком много запросов. Попробуйте позже."
        case .invalidResponse: return "Некорректный ответ сервера."
        case .message(let text): return text
        }
    }
}

/// Сеть: единственный маршрут — стриминг ответа модели через прокси на Vercel.
enum Backend {
    static let baseURL = "https://hydrogen-sources-proxy.vercel.app"

    /// POST /api/chat. Пароль приложения вшит в сборку. Ответ приходит потоком SSE.
    static func chatRequest(body: Data) throws -> URLRequest {
        guard let password = EmbeddedSecrets.proxyPassword else {
            throw APIError.message("Пароль приложения не вшит в сборку. Проверьте секрет PROXY_PASSWORD в GitHub.")
        }
        guard let url = URL(string: baseURL + "/api/chat") else { throw APIError.invalidResponse }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue(password, forHTTPHeaderField: "X-Proxy-Password")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.httpBody = body
        return request
    }

    static func validateStatus(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        switch http.statusCode {
        case 200..<300: return
        case 401: throw APIError.message("Сервер отклонил пароль приложения (401).")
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
}
