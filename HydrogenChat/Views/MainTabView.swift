import SwiftUI

/// Нижние вкладки: «Чат» и «Настройки». Чаты загружаются из файлов на iPhone.
struct MainTabView: View {
    @StateObject private var viewModel = ChatViewModel()
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            ChatView(viewModel: viewModel, onOpenSettings: { tab = 1 })
                .tabItem { Label("Чат", systemImage: "bubble.left.and.bubble.right") }
                .tag(0)

            SettingsView(viewModel: viewModel)
                .tabItem { Label("Настройки", systemImage: "gearshape") }
                .tag(1)
        }
        .accentColor(Theme.iconDefault)
        .onAppear { viewModel.loadChats() }
    }
}
