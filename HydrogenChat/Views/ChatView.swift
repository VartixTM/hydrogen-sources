import SwiftUI
import UIKit

/// Экран чата по макету: боковое меню слева, приветствие с логотипом, лента сообщений,
/// карточка ввода внизу с кнопкой вложения.
struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    let onOpenAccount: () -> Void
    @EnvironmentObject private var session: SessionStore

    @State private var inputText = ""
    @State private var drawerOpen = false
    @State private var showFileImporter = false

    var body: some View {
        GeometryReader { geo in
            let drawerWidth = geo.size.width * 0.64

            ZStack(alignment: .leading) {
                mainContent

                if drawerOpen {
                    Color.black.opacity(0.15)
                        .ignoresSafeArea()
                        .onTapGesture { setDrawer(false) }
                }

                DrawerView(
                    viewModel: viewModel,
                    username: session.username,
                    onClose: { setDrawer(false) },
                    onNewChat: {
                        viewModel.newChat()
                        setDrawer(false)
                    },
                    onOpenAccount: {
                        setDrawer(false)
                        onOpenAccount()
                    }
                )
                .frame(width: drawerWidth)
                .frame(maxHeight: .infinity)
                .background(Color.white.ignoresSafeArea())
                .offset(x: drawerOpen ? 0 : -drawerWidth - 1)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear { hideKeyboard() }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.item],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
        .alert(
            "Ошибка",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("OK", role: .cancel) {} },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            topBar

            if viewModel.messages.isEmpty {
                Spacer()
                greeting
                Spacer()
            } else {
                messageList
            }

            if let attachment = viewModel.pendingAttachment {
                attachmentChip(attachment)
            }

            InputBar(
                text: $inputText,
                isGenerating: viewModel.isGenerating,
                onSend: sendCurrentText,
                onStop: viewModel.stop,
                onAttach: { showFileImporter = true }
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(AppBackground().ignoresSafeArea())
    }

    private var topBar: some View {
        HStack {
            Button {
                setDrawer(true)
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(Theme.iconDefault)
                    .frame(width: 43, height: 43)
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private var greeting: some View {
        VStack(spacing: 16) {
            Image("HydrogenLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 96, height: 96)

            Text(greetingText)
                .font(Theme.serifBoldFont(size: 28))
                .foregroundColor(Theme.greetingText)
                .multilineTextAlignment(.center)
                .frame(width: 318)
        }
    }

    private var greetingText: String {
        session.username.map { "Welcome, \($0)" } ?? "Welcome"
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(viewModel.messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)
            }
            .onChange(of: viewModel.messages.count) { _ in
                scrollToBottom(proxy)
            }
            .onChange(of: viewModel.messages.last?.text) { _ in
                scrollToBottom(proxy)
            }
        }
    }

    private func attachmentChip(_ attachment: Attachment) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "paperclip")
            Text(attachment.name)
                .font(.system(size: 14))
                .lineLimit(1)
            Spacer()
            Button {
                viewModel.pendingAttachment = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
        }
        .foregroundColor(Theme.iconDefault)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.border, lineWidth: 1))
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private func setDrawer(_ open: Bool) {
        withAnimation(.easeInOut(duration: 0.25)) {
            drawerOpen = open
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        guard let last = viewModel.messages.last else { return }
        withAnimation(.easeOut(duration: 0.2)) {
            proxy.scrollTo(last.id, anchor: .bottom)
        }
    }

    private func sendCurrentText() {
        let text = inputText
        inputText = ""
        viewModel.send(text)
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            Task { @MainActor in
                do {
                    viewModel.pendingAttachment = try await AttachmentReader.read(url)
                } catch {
                    viewModel.errorMessage = error.localizedDescription
                }
            }
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }

    /// Клавиатура не должна открываться сама при запуске.
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
