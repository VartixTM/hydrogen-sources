import Foundation

/// Состояние входа: проверка сохранённой сессии, вход, регистрация, выход.
@MainActor
final class SessionStore: ObservableObject {
    enum State: Equatable {
        case loading
        case loggedOut
        case loggedIn(String)
    }

    @Published private(set) var state: State = .loading
    @Published private(set) var isBusy = false
    @Published var errorMessage: String?

    var username: String? {
        if case .loggedIn(let name) = state { return name }
        return nil
    }

    /// При запуске проверяем сохранённый токен на сервере.
    func restore() async {
        guard KeychainManager.read(.sessionToken) != nil else {
            state = .loggedOut
            return
        }
        do {
            let me = try await Backend.me()
            state = .loggedIn(me.username)
        } catch let error as APIError {
            if case .unauthorized = error { KeychainManager.delete(.sessionToken) }
            state = .loggedOut
            errorMessage = error.localizedDescription
        } catch {
            state = .loggedOut
            errorMessage = error.localizedDescription
        }
    }

    func login(username: String, password: String) async {
        await authenticate { try await Backend.login(username: username, password: password) }
    }

    func register(username: String, password: String) async {
        await authenticate { try await Backend.register(username: username, password: password) }
    }

    func logout() async {
        try? await Backend.logout()
        KeychainManager.delete(.sessionToken)
        errorMessage = nil
        state = .loggedOut
    }

    private func authenticate(_ action: () async throws -> AuthResponse) async {
        isBusy = true
        defer { isBusy = false }
        do {
            let response = try await action()
            KeychainManager.save(response.token, for: .sessionToken)
            errorMessage = nil
            state = .loggedIn(response.username)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
