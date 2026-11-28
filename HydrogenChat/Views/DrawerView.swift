import SwiftUI

/// Боковое меню по макету: заголовок, поиск, список чатов, строка пользователя внизу.
struct DrawerView: View {
    @ObservedObject var viewModel: ChatViewModel
    let username: String?
    let onClose: () -> Void
    let onNewChat: () -> Void
    let onOpenAccount: () -> Void

    @State private var search = ""

    private var filtered: [ChatSummary] {
        search.isEmpty
            ? viewModel.chats
            : viewModel.chats.filter { $0.title.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 18))
                        .foregroundColor(Theme.iconDefault)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)

                Text("Hydrogen")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Theme.iconDefault)

                Spacer()

                Button(action: onNewChat) {
                    Image(systemName: "plus.circle")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.iconDefault)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isGenerating)
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)

            searchField
                .padding(.horizontal, 16)
                .padding(.top, 12)

            Text("Chats")
                .font(.system(size: 13))
                .foregroundColor(Theme.secondaryText)
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 6)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    ForEach(filtered) { chat in
                        chatRow(chat)
                    }
                }
                .padding(.horizontal, 12)
            }

            Divider()

            Button(action: onOpenAccount) {
                HStack(spacing: 10) {
                    Image("HydrogenLogo")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 28, height: 28)
                        .clipShape(Circle())
                    Text(username ?? "")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Theme.iconDefault)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .buttonStyle(.plain)
        }
        .padding(.bottom, 8)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Theme.placeholder)
            TextField("Search", text: $search)
                .font(.system(size: 15))
                .disableAutocorrection(true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.border, lineWidth: 1)
        )
    }

    private func chatRow(_ chat: ChatSummary) -> some View {
        let isCurrent = chat.id == viewModel.currentChatID
        return Button {
            Task {
                await viewModel.open(chat)
                onClose()
            }
        } label: {
            Text(chat.title)
                .font(.system(size: 15))
                .foregroundColor(Theme.iconDefault)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isCurrent ? Color.white : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(isCurrent ? Theme.border : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                Task { await viewModel.delete(chat) }
            } label: {
                Label("Удалить чат", systemImage: "trash")
            }
        }
    }
}
