import Foundation
import Account

@MainActor
final class AuthenticationViewModel: ObservableObject {
    @Published private(set) var isSigningIn = false
    @Published var showError = false

    private let account: AccountService

    init(account: AccountService? = nil) {
        self.account = account ?? .shared
    }

    var isAppleSignInEnabled: Bool { account.isAppleSignInEnabled }
    var isGoogleSignInEnabled: Bool { account.isGoogleSignInEnabled }
    var isSignInAvailable: Bool { account.isSignInAvailable }

    func signInWithApple() async {
        await signIn { try await self.account.signInWithApple() }
    }

    func signInWithGoogle() async {
        await signIn { try await self.account.signInWithGoogle() }
    }

    private func signIn(_ operation: () async throws -> Void) async {
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            try await operation()
        } catch {
            if !AccountService.isCancellation(error) {
                debugPrint(error)
                showError = true
            }
        }
    }
}
