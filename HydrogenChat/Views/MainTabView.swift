import SwiftUI

/// Нижние вкладки: «Чат» и «Аккаунт».
struct MainTabView: View {
    @ObservedObject var viewModel: ChatViewModel
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            ChatView(viewModel: viewModel, onOpenAccount: { tab = 1 })
                .tabItem { Label("Чат", systemImage: "bubble.left.and.bubble.right") }
                .tag(0)

            AccountView(viewModel: viewModel)
                .tabItem { Label("Аккаунт", systemImage: "person.crop.circle") }
                .tag(1)
        }
        .accentColor(Theme.iconDefault)
        .task { await viewModel.loadChats() }
    }
}
