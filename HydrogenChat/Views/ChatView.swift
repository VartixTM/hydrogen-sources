import SwiftUI

/// Главный экран по макету Figma «HydrogenChat / Mobile Chat»:
/// радиальный фон, приветствие с логотипом по центру, карточка ввода внизу,
/// кнопка меню (FAB) слева вверху. Когда есть сообщения, приветствие уходит, появляется лента.
struct ChatView: View {
    @StateObject private var viewModel = ChatViewModel()
    @State private var inputText = ""
    @State private var showSettings = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            backgroundGradient

            VStack(spacing: 0) {
                if viewModel.messages.isEmpty {
                    Spacer()
                    greeting
                    Spacer()
                } else {
                    messageList
                }

                InputBar(
                    text: $inputText,
                    isGenerating: viewModel.isGenerating,
                    onSend: sendCurrentText,
                    onStop: viewModel.stop
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }

            menuButton
                .padding(.leading, 16)
                .padding(.top, 16)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(mode: $viewModel.mode)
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

    private var backgroundGradient: some View {
        RadialGradient(
            gradient: Gradient(colors: [Theme.gradientCenter, Theme.gradientMid, Theme.gradientEdge]),
            center: UnitPoint(x: 0.33, y: 0.56),
            startRadius: 0,
            endRadius: 300
        )
        .ignoresSafeArea()
    }

    private var greeting: some View {
        VStack(spacing: 0) {
            logo
            // В макете «Welcome, {name}». Поля имени пока нет, поэтому только «Welcome».
            Text("Welcome")
                .font(Theme.serifBoldFont(size: 28))
                .foregroundColor(Theme.greetingText)
                .multilineTextAlignment(.center)
                .frame(width: 318)
        }
    }

    /// Логотип из Figma добавляется в Assets как «HydrogenLogo».
    /// Пока файла нет, показывается заглушка, чтобы экран не был пустым.
    @ViewBuilder
    private var logo: some View {
        if UIImage(named: "HydrogenLogo") != nil {
            Image("HydrogenLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 118, height: 56)
                .opacity(0.7)
        } else {
            Text("H")
                .font(.system(size: 36, weight: .bold, design: .serif))
                .foregroundColor(Theme.greetingText)
                .frame(width: 118, height: 56)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.greetingText, lineWidth: 1))
        }
    }

    /// Кнопка 43×43 из макета (Material 3 FAB, primary container).
    private var menuButton: some View {
        Menu {
            Button("Новый чат") { viewModel.clear() }
                .disabled(viewModel.isGenerating)
            Button("Настройки") { showSettings = true }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Theme.iconDefault)
                .frame(width: 43, height: 43)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.fabFill)
                )
                .shadow(color: Color.black.opacity(0.3), radius: 3, x: 0, y: 1)
                .shadow(color: Color.black.opacity(0.15), radius: 8, x: 0, y: 4)
        }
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
                .padding(.top, 72)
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
}
