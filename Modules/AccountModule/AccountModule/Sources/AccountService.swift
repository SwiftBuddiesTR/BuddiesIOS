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

    /// Google sign-in needs a Google Cloud OAuth client configured in Supabase first.
    /// Flip `SUPABASE_GOOGLE_ENABLED` in Project.swift once that's done.
    public var isGoogleSignInEnabled: Bool {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_GOOGLE_ENABLED") as? Bool ?? false
    }

    private let client: SupabaseClient
    private var authStateTask: Task<Void, Never>?

    init(client: SupabaseClient = SupabaseProvider.client) {
        self.client = client
        authStateTask = Task { [weak self] in
            for await (_, session) in client.auth.authStateChanges {
                self?.userID = session.flatMap { $0.isExpired ? nil : $0.user.id }
            }
        }
    }

    public func signInWithApple() async throws {
        let result = try await SignInAppleHelper().startSignInWithAppleFlow()
        let session = try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: result.idToken, nonce: result.nonce)
        )

        if let fullName = result.fullName {
            _ = try? await client
                .from("profiles")
                .update(["full_name": fullName])
                .eq("id", value: session.user.id)
                .execute()
        }
    }

    public func signInWithGoogle() async throws {
        try await client.auth.signInWithOAuth(provider: .google, redirectTo: SupabaseProvider.redirectURL)
    }

    public func signOut() async throws {
        try await client.auth.signOut()
    }

    /// Deletes the account server-side, then clears the local session.
    public func deleteAccount() async throws {
        try await client.functions.invoke("delete-account", options: .init(method: .post))
        try? await client.auth.signOut(scope: .local)
    }

    /// True when the error only means the person closed the sign-in sheet.
    public static func isCancellation(_ error: Error) -> Bool {
        if let error = error as? ASAuthorizationError, error.code == .canceled { return true }
        if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin { return true }
        return error is CancellationError
    }
}
