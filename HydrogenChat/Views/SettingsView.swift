import SwiftUI

struct SettingsView: View {
    @Binding var mode: APIMode
    @Environment(\.dismiss) private var dismiss

    @State private var proxyPassword = ""
    @State private var openRouterKey = ""
    @State private var saveMessage: String?

    private var passwordIsEmbedded: Bool { EmbeddedSecrets.proxyPassword != nil }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Режим сети"), footer: Text(footerText)) {
                    Picker("Режим", selection: $mode) {
                        Text("Прокси (рекомендуется)").tag(APIMode.proxy)
                        Text("Напрямую (ключ в Keychain)").tag(APIMode.direct)
                    }
                    .pickerStyle(.segmented)
                }

                if mode == .proxy {
                    Section(
                        header: Text("Прокси"),
                        footer: Text(passwordIsEmbedded
                                     ? "Пароль вшит в сборку, вводить ничего не нужно."
                                     : "Пароль в сборку не вшит, введите его здесь. Он хранится в Keychain.")
                    ) {
                        if !passwordIsEmbedded {
                            SecureField("Пароль прокси", text: $proxyPassword)
                            Button("Сохранить пароль") {
                                save(proxyPassword, for: .proxyPassword)
                            }
                        }
                    }
                } else {
                    Section(header: Text("OpenRouter"), footer: Text("Ключ хранится в Keychain. В коде ключа нет.")) {
                        SecureField("API-ключ OpenRouter", text: $openRouterKey)
                        Button("Сохранить ключ") {
                            save(openRouterKey, for: .openRouterKey)
                        }
                    }
                }

                if let saveMessage {
                    Section { Text(saveMessage).foregroundColor(Theme.secondaryText) }
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }

    private var footerText: String {
        mode == .proxy
            ? "Запросы идут через прокси на Vercel. Ключ OpenRouter хранится только там."
            : "Запросы идут напрямую в OpenRouter с ключом из Keychain."
    }

    private func save(_ value: String, for key: KeychainManager.Key) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            saveMessage = "Поле пустое, ничего не сохранено."
            return
        }
        saveMessage = KeychainManager.save(trimmed, for: key) ? "Сохранено." : "Не удалось сохранить в Keychain."
        if key == .proxyPassword { proxyPassword = "" }
        if key == .openRouterKey { openRouterKey = "" }
    }
}
