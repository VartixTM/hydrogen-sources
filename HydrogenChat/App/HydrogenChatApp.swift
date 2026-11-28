import SwiftUI
import UIKit

@main
struct HydrogenChatApp: App {
    init() {
        // TextEditor на iOS 15 рисует системный фон, из-за него поле было чёрным.
        UITextView.appearance().backgroundColor = .clear
    }

    var body: some Scene {
        WindowGroup {
            // Макет светлый, тёмной темы в Figma нет.
            MainTabView()
                .preferredColorScheme(.light)
        }
    }
}
