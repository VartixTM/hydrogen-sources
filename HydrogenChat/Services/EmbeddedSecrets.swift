// Шаблон. В CI этот файл перезаписывается скриптом scripts/embed_secrets.py
// значением секрета PROXY_PASSWORD (в закодированном виде). В репозиторий реальный пароль не попадает.
// Локально файл остаётся пустым, и пароль вводится в Настройках.
enum EmbeddedSecrets {
    static let encodedProxyPassword: [UInt8] = []
    static let pad: [UInt8] = []

    /// Пароль прокси, восстановленный из XOR с pad. Это обфускация, а не защита:
    /// бинарник можно разобрать, поэтому пароль должен быть ограничен по квоте на стороне прокси.
    static var proxyPassword: String? {
        guard !encodedProxyPassword.isEmpty, encodedProxyPassword.count == pad.count else {
            return nil
        }
        let bytes = zip(encodedProxyPassword, pad).map { $0 ^ $1 }
        return String(bytes: bytes, encoding: .utf8)
    }
}
