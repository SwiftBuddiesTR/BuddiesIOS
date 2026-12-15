import Foundation

struct SignInWithAppleResult {
    let idToken: String
    /// The raw nonce; Apple received its SHA-256 hash.
    let nonce: String
    /// Apple only shares the name on the very first sign-in.
    let fullName: String?
}
