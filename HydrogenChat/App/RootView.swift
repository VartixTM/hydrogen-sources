import SwiftUI

/// Корень: пока не проверили сессию, показываем фон; без входа — экран входа; с входом — вкладки.
struct RootView: View {
    @StateObject private var session = SessionStore()
    @StateObject private var chatViewModel = ChatViewModel()

    var body: some View {
        Group {
            switch session.state {
            case .loading:
                ZStack {
                    AppBackground().ignoresSafeArea()
                    ProgressView()
                }
            case .loggedOut:
                AuthView()
            case .loggedIn:
                MainTabView(viewModel: chatViewModel)
            }
        }
        .environmentObject(session)
        .task { await session.restore() }
        .preferredColorScheme(.light)
    }
}
