//
//  AccountService.swift
//  Account
//

import Foundation
import AuthenticationServices
import Supabase
import Network

/// Signed-in state and account actions. Browsing works without an account;
/// creating events and editing a profile need one.
@MainActor
public final class AccountService: ObservableObject {
    public static let shared = AccountService()

    @Published public private(set) var userID: UUID?

    public var isSignedIn: Bool { userID != nil }

    /// Off while Buddies shares its Supabase project with another app: people who use both apps
    /// would share one login. Flip `SUPABASE_APPLE_ENABLED` in Project.swift to turn it on.
    public var isAppleSignInEnabled: Bool {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_APPLE_ENABLED") as? Bool ?? false
    }

    /// Google sign-in needs a Google Cloud OAuth client configured in Supabase first.
    /// Flip `SUPABASE_GOOGLE_ENABLED` in Project.swift once that's done.
    public var isGoogleSignInEnabled: Bool {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_GOOGLE_ENABLED") as? Bool ?? false
    }

    /// False when every provider is turned off; screens then explain that sign-in is unavailable.
    public var isSignInAvailable: Bool {
        isAppleSignInEnabled || isGoogleSignInEnabled
    }

    private let client: SupabaseClient
    private var authStateTask: Task<Void, Never>?

    init(client: SupabaseClient = SupabaseProvider.client) {
        self.client = client
        authStateTask = Task { [weak self] in
            for await (event, session) in client.auth.authStateChanges {
                self?.userID = session.flatMap { $0.isExpired ? nil : $0.user.id }
                if event == .signedIn {
                    await self?.ensureProfile()
                }
            }
        }
    }

    public func signInWithApple() async throws {
        let result = try await SignInAppleHelper().startSignInWithAppleFlow()
        try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: result.idToken, nonce: result.nonce)
        )
        // Apple only shares the name on the first sign-in, so pass it along now.
        await ensureProfile(fullName: result.fullName)
    }

    public func signInWithGoogle() async throws {
        try await client.auth.signInWithOAuth(provider: .google, redirectTo: SupabaseProvider.redirectURL)
    }

    public func signOut() async throws {
        try await client.auth.signOut()
    }

    /// Deletes everything Buddies stores about the person, then signs out. The login itself is
    /// shared with the host project's other app, so it stays.
    public func deleteAccount() async throws {
        try await client.rpc("delete_account").execute()
        try? await client.auth.signOut()
    }

    /// Buddies doesn't hook into sign-ups on the shared project, so it creates the person's
    /// profile on their first sign-in here instead.
    private func ensureProfile(fullName: String? = nil) async {
        do {
            try await client.rpc("ensure_profile", params: ["p_full_name": fullName]).execute()
        } catch {
            debugPrint(error)
        }
    }

    /// True when the error only means the person closed the sign-in sheet.
    public static func isCancellation(_ error: Error) -> Bool {
        if let error = error as? ASAuthorizationError, error.code == .canceled { return true }
        if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin { return true }
        return error is CancellationError
    }
}
