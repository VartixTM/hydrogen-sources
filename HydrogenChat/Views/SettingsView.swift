import SwiftUI

/// Вкладка «Настройки»: удаление всех чатов с подтверждением.
struct SettingsView: View {
    @ObservedObject var viewModel: ChatViewModel
    @State private var showDeleteSheet = false

    var body: some View {
        NavigationView {
            Form {
                Section(
                    header: Text("Чаты"),
                    footer: Text("Чаты хранятся на iPhone в папке Hydrogen. Её видно в приложении «Файлы».")
                ) {
                    Button(role: .destructive) {
                        showDeleteSheet = true
                    } label: {
                        Label("Удалить все чаты", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Настройки")
            .sheet(isPresented: $showDeleteSheet) {
                DeleteChatsSheet(viewModel: viewModel)
            }
        }
        .navigationViewStyle(.stack)
    }
}

/// Подтверждение удаления: фразу нужно ввести точно.
struct DeleteChatsSheet: View {
    @ObservedObject var viewModel: ChatViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var typed = ""

    private var matches: Bool { typed == ChatStore.confirmPhrase }

    var body: some View {
        NavigationView {
            Form {
                Section(
                    header: Text("Подтверждение"),
                    footer: Text("Введите фразу точно, как написано: \(ChatStore.confirmPhrase)")
                ) {
                    TextField(ChatStore.confirmPhrase, text: $typed)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section {
                    Button(role: .destructive) {
                        viewModel.deleteAll()
                        dismiss()
                    } label: {
                        Text("Удалить все чаты")
                    }
                    .disabled(!matches)
                }
            }
            .navigationTitle("Удаление чатов")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") { dismiss() }
                }
            }
        }
    }
}
