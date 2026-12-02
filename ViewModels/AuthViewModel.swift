import Foundation
import Observation
import FirebaseAuth

@Observable @MainActor
final class AuthViewModel {
    var user: AppUser?
    var isBusy = false
    var errorMessage: String?

    @ObservationIgnored private var authListener: AuthStateDidChangeListenerHandle?

    init() {
        guard FirebaseService.isConfigured else { return }
        if let current = Auth.auth().currentUser {
            user = AppUser(id: current.uid, fullName: current.displayName ?? "Typist", email: current.email ?? "", personalBestWPM: 0)
        }
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, firebaseUser in
            Task { @MainActor in await self?.handleAuthChange(firebaseUser) }
        }
    }

    private func handleAuthChange(_ firebaseUser: FirebaseAuth.User?) async {
        guard let firebaseUser else {
            user = nil
            return
        }

        if let profile = try? await FirebaseService.fetchProfile(uid: firebaseUser.uid) {
            user = profile
        } else {
            let fallback = AppUser(
                id: firebaseUser.uid,
                fullName: firebaseUser.displayName ?? "Typist",
                email: firebaseUser.email ?? "",
                personalBestWPM: 0
            )
            user = fallback
            try? await FirebaseService.createProfile(uid: fallback.id, fullName: fallback.fullName, email: fallback.email)
        }
    }

    func logIn(email: String, password: String) async -> Bool {
        guard !isBusy else { return false }
        errorMessage = nil

        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty else { return fail("Please enter your email address.") }
        guard isValidEmail(cleanEmail) else { return fail("Please enter a valid email address.") }
        guard !password.isEmpty else { return fail("Please enter your password.") }
        guard FirebaseService.isConfigured else { return fail(AppError.firebaseNotConfigured.localizedDescription) }

        isBusy = true
        defer { isBusy = false }

        do {
            try await Auth.auth().signIn(withEmail: cleanEmail, password: password)
            return true
        } catch {
            return fail(friendlyMessage(for: error))
        }
    }

    func signUp(fullName: String, email: String, password: String, confirmPassword: String) async -> Bool {
        guard !isBusy else { return false }
        errorMessage = nil

        let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanName.isEmpty else { return fail("Please enter your full name.") }
        guard !cleanEmail.isEmpty else { return fail("Please enter your email address.") }
        guard isValidEmail(cleanEmail) else { return fail("Please enter a valid email address.") }
        guard !password.isEmpty else { return fail("Please choose a password.") }
        guard password.count >= 6 else { return fail("Password must be at least 6 characters.") }
        guard !confirmPassword.isEmpty else { return fail("Please confirm your password.") }
        guard password == confirmPassword else { return fail("Passwords do not match.") }
        guard FirebaseService.isConfigured else { return fail(AppError.firebaseNotConfigured.localizedDescription) }

        isBusy = true
        defer { isBusy = false }

        do {
            let result = try await Auth.auth().createUser(withEmail: cleanEmail, password: password)
            let changeRequest = result.user.createProfileChangeRequest()
            changeRequest.displayName = cleanName
            try await changeRequest.commitChanges()

            try await FirebaseService.createProfile(uid: result.user.uid, fullName: cleanName, email: cleanEmail)
            user = AppUser(id: result.user.uid, fullName: cleanName, email: cleanEmail, personalBestWPM: 0)
            return true
        } catch {
            return fail(friendlyMessage(for: error))
        }
    }

    func logOut() {
        errorMessage = nil
        do {
            try Auth.auth().signOut()
            user = nil
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    func refreshProfile() async {
        guard let uid = user?.id, let profile = try? await FirebaseService.fetchProfile(uid: uid) else { return }
        user = profile
    }

    func updatePersonalBestIfNeeded(_ wpm: Double) {
        guard var currentUser = user, wpm > currentUser.personalBestWPM else { return }
        currentUser.personalBestWPM = wpm
        user = currentUser
    }

    private func fail(_ message: String) -> Bool {
        errorMessage = message
        return false
    }

    private func isValidEmail(_ email: String) -> Bool {
        email.range(of: #"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil
    }

    private func friendlyMessage(for error: Error) -> String {
        switch AuthErrorCode(rawValue: (error as NSError).code) {
        case .invalidEmail: "That email address does not look right."
        case .wrongPassword, .invalidCredential: "Incorrect email or password."
        case .userNotFound: "No account found with that email."
        case .emailAlreadyInUse: "An account with this email already exists."
        case .weakPassword: "Password is too weak. Use at least 6 characters."
        case .networkError: "Network error. Please check your connection."
        case .tooManyRequests: "Too many attempts. Please try again later."
        default: error.localizedDescription
        }
    }
}
