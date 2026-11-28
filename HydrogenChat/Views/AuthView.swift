import SwiftUI

/// Экран входа и регистрации.
struct AuthView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var isRegister = false
    @State private var username = ""
    @State private var password = ""

    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()

            VStack(spacing: 16) {
                Image("HydrogenLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)

                Text("Hydrogen")
                    .font(Theme.serifBoldFont(size: 28))
                    .foregroundColor(Theme.greetingText)

                Picker("Режим", selection: $isRegister) {
                    Text("Вход").tag(false)
                    Text("Регистрация").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                TextField("Логин", text: $username)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .textFieldStyle(.roundedBorder)

                SecureField("Пароль", text: $password)
                    .textFieldStyle(.roundedBorder)

                if isRegister {
                    Text("Логин: 3–20 символов, латиница, цифры или _. Пароль: от 8 символов.")
                        .font(.footnote)
                        .foregroundColor(Theme.secondaryText)
                        .multilineTextAlignment(.center)
                }

                if let error = session.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }

                Button(action: submit) {
                    Text(isRegister ? "Создать аккаунт" : "Войти")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.iconDefault)
                .disabled(session.isBusy || username.isEmpty || password.isEmpty)
            }
            .padding(24)
            .frame(maxWidth: 360)
        }
    }

    private func submit() {
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let secret = password
        Task {
            if isRegister {
                await session.register(username: name, password: secret)
            } else {
                await session.login(username: name, password: secret)
            }
        }
    }
}
