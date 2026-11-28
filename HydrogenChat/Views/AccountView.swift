import SwiftUI

/// Вкладка «Аккаунт»: имя, выход, удаление всех чатов с подтверждением.
struct AccountView: View {
    @EnvironmentObject private var session: SessionStore
    @ObservedObject var viewModel: ChatViewModel
    @State private var showDeleteSheet = false

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack(spacing: 14) {
                        Image("HydrogenLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.username ?? "")
                                .font(.headline)
                            Text("Аккаунт Hydrogen")
                                .font(.footnote)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteSheet = true
                    } label: {
                        Label("Удалить все чаты", systemImage: "trash")
                    }
                }

                Section {
                    Button(role: .destructive) {
                        Task {
                            await session.logout()
                            viewModel.reset()
                        }
                    } label: {
                        Label("Выйти из аккаунта", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }

                if let error = viewModel.errorMessage {
                    Section {
                        Text(error).foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Аккаунт")
            .sheet(isPresented: $showDeleteSheet) {
                DeleteChatsSheet(viewModel: viewModel)
            }
        }
        .navigationViewStyle(.stack)
    }
}

/// Подтверждение удаления: нужно ввести фразу точно.
struct DeleteChatsSheet: View {
    @ObservedObject var viewModel: ChatViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var typed = ""
    @State private var isDeleting = false

    private var matches: Bool { typed == Backend.confirmPhrase }

    var body: some View {
        NavigationView {
            Form {
                Section(
                    header: Text("Подтверждение"),
                    footer: Text("Введите фразу точно, как написано: \(Backend.confirmPhrase)")
                ) {
                    TextField(Backend.confirmPhrase, text: $typed)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section {
                    Button(role: .destructive) {
                        isDeleting = true
                        Task {
                            await viewModel.deleteAll()
                            isDeleting = false
                            dismiss()
                        }
                    } label: {
                        Text("Удалить все чаты")
                    }
                    .disabled(!matches || isDeleting)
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
