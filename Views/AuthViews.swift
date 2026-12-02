import SwiftUI

// MARK: - Login

struct LoginView: View {
    @Environment(AuthViewModel.self) private var auth

    @State private var email = ""
    @State private var password = ""
    @FocusState private var emailFocused: Bool
    @FocusState private var passwordFocused: Bool

    var body: some View {
        AppBackground {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        VStack(spacing: 12) {
                            Image(systemName: "keyboard")
                                .font(.system(size: 30, weight: .medium)).foregroundStyle(AppColor.primary)
                                .frame(width: 68, height: 64)
                                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(AppColor.card))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(AppColor.border, lineWidth: 1))
                            TypeSprintLogo(size: 26)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("TypeSprint")

                        VStack(spacing: 6) {
                            Text("Welcome Back").font(.system(size: 28, weight: .bold)).foregroundStyle(AppColor.textPrimary)
                            Text("Log in to your account").font(.system(size: 15)).foregroundStyle(AppColor.textSecondary)
                        }
                        .multilineTextAlignment(.center)
                        .padding(.top, 26)

                        VStack(spacing: 12) {
                            AppTextField(
                                icon: "envelope", placeholder: "Email", text: $email,
                                keyboardType: .emailAddress, textContentType: .emailAddress,
                                submitLabel: .next, focus: $emailFocused
                            ) { passwordFocused = true }

                            AppTextField(
                                icon: "lock", placeholder: "Password", text: $password,
                                isSecure: true, textContentType: .password,
                                submitLabel: .go, focus: $passwordFocused, onSubmit: submit
                            )
                        }
                        .padding(.top, 28)

                        if let message = auth.errorMessage {
                            FormMessage(message: message).padding(.top, 14).transition(.opacity)
                        }

                        AuthSubmitButton(title: "Log In", busyTitle: "Logging In…", isBusy: auth.isBusy, action: submit)
                            .padding(.top, 20)

                        NavigationLink { RegisterView() } label: {
                            AuthPromptLabel(prompt: "Don't have an account?", action: "Sign Up")
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 10)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                    .animation(.easeInOut(duration: 0.2), value: auth.errorMessage)
                }
                .scrollDismissesKeyboard(.interactively)
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar { KeyboardDoneToolbar(onDone: dismissKeyboard) }
        .onAppear { auth.errorMessage = nil }
        .onChange(of: email) { _, _ in auth.errorMessage = nil }
        .onChange(of: password) { _, _ in auth.errorMessage = nil }
    }

    private func submit() {
        guard !auth.isBusy else { return }
        dismissKeyboard()
        Task { _ = await auth.logIn(email: email, password: password) }
    }

    private func dismissKeyboard() {
        emailFocused = false
        passwordFocused = false
    }
}

// MARK: - Register

struct RegisterView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    @FocusState private var nameFocused: Bool
    @FocusState private var emailFocused: Bool
    @FocusState private var passwordFocused: Bool
    @FocusState private var confirmPasswordFocused: Bool

    private var passwordMismatch: Bool { !confirmPassword.isEmpty && password != confirmPassword }
    private var focusedFieldID: String? {
        if nameFocused { "name" } else if emailFocused { "email" } else if passwordFocused { "password" } else if confirmPasswordFocused { "confirm" } else { nil }
    }

    var body: some View {
        AppBackground {
            GeometryReader { proxy in
                ScrollViewReader { scroller in
                    ScrollView {
                        VStack(spacing: 0) {
                            VStack(spacing: 8) {
                                Text("Create Account").font(.system(size: 28, weight: .bold)).foregroundStyle(AppColor.textPrimary)
                                Text("Join TypeSprint and start improving your typing speed.")
                                    .font(.system(size: 15)).foregroundStyle(AppColor.textSecondary)
                                    .multilineTextAlignment(.center).lineSpacing(2).padding(.horizontal, 12)
                            }
                            .padding(.top, 8)

                            VStack(spacing: 12) {
                                AppTextField(
                                    icon: "person", placeholder: "Full Name", text: $fullName,
                                    textContentType: .name, capitalization: .words,
                                    submitLabel: .next, focus: $nameFocused
                                ) { emailFocused = true }
                                    .id("name")

                                AppTextField(
                                    icon: "envelope", placeholder: "Email", text: $email,
                                    keyboardType: .emailAddress, textContentType: .emailAddress,
                                    submitLabel: .next, focus: $emailFocused
                                ) { passwordFocused = true }
                                    .id("email")

                                AppTextField(
                                    icon: "lock", placeholder: "Password", text: $password,
                                    isSecure: true, textContentType: .newPassword,
                                    submitLabel: .next, focus: $passwordFocused
                                ) { confirmPasswordFocused = true }
                                    .id("password")

                                AppTextField(
                                    icon: "lock", placeholder: "Confirm Password", text: $confirmPassword,
                                    isSecure: true, textContentType: .newPassword,
                                    submitLabel: .go, focus: $confirmPasswordFocused, onSubmit: submit
                                )
                                    .id("confirm")
                            }
                            .padding(.top, 26)

                            if passwordMismatch {
                                HStack(spacing: 6) {
                                    Image(systemName: "exclamationmark.circle.fill")
                                    Text("Passwords do not match.")
                                    Spacer(minLength: 0)
                                }
                                .font(.system(size: 12, weight: .medium)).foregroundStyle(AppColor.incorrect)
                                .padding(.top, 8).padding(.leading, 2)
                                .accessibilityElement(children: .combine)
                            }

                            if let message = auth.errorMessage {
                                FormMessage(message: message).padding(.top, 12).transition(.opacity)
                            }

                            AuthSubmitButton(title: "Sign Up", busyTitle: "Creating Account…", isBusy: auth.isBusy, action: submit)
                                .padding(.top, 20)

                            Button { dismiss() } label: {
                                AuthPromptLabel(prompt: "Already have an account?", action: "Log In")
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 10)
                        }
                        .padding(.horizontal, 24).padding(.vertical, 16)
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                        .animation(.easeInOut(duration: 0.2), value: auth.errorMessage)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .scrollBounceBehavior(.basedOnSize)
                    // Keep the focused field centered so lower fields and Sign Up aren't hidden by the keyboard.
                    .onChange(of: focusedFieldID) { _, id in
                        guard let id else { return }
                        withAnimation(.easeInOut(duration: 0.25)) { scroller.scrollTo(id, anchor: .center) }
                    }
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .tint(AppColor.primary)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar { KeyboardDoneToolbar(onDone: dismissKeyboard) }
        .onAppear { auth.errorMessage = nil }
        .onChange(of: fullName) { _, _ in auth.errorMessage = nil }
        .onChange(of: email) { _, _ in auth.errorMessage = nil }
        .onChange(of: password) { _, _ in auth.errorMessage = nil }
        .onChange(of: confirmPassword) { _, _ in auth.errorMessage = nil }
    }

    private func submit() {
        guard !auth.isBusy else { return }
        dismissKeyboard()
        Task { _ = await auth.signUp(fullName: fullName, email: email, password: password, confirmPassword: confirmPassword) }
    }

    private func dismissKeyboard() {
        nameFocused = false
        emailFocused = false
        passwordFocused = false
        confirmPasswordFocused = false
    }
}

private struct AuthSubmitButton: View {
    let title: String
    let busyTitle: String
    let isBusy: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isBusy { ProgressView().tint(.white) }
                Text(isBusy ? busyTitle : title)
            }
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(isBusy)
        .opacity(isBusy ? 0.85 : 1)
    }
}

private struct AuthPromptLabel: View {
    let prompt: String
    let action: String

    var body: some View {
        HStack(spacing: 4) {
            Text(prompt).foregroundStyle(AppColor.textSecondary)
            Text(action).fontWeight(.semibold).foregroundStyle(AppColor.primary)
        }
        .font(.system(size: 15))
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack {
        LoginView().environment(AuthViewModel())
    }
}
