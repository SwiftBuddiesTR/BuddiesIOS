//
//  SupabaseProvider.swift
//  Network
//

import Foundation
import Supabase

/// Shared Supabase client. The URL and publishable key come from the app's Info.plist, which
/// Tuist fills from TUIST_SUPABASE_URL and TUIST_SUPABASE_PUBLISHABLE_KEY (see supabase/README.md).
public enum SupabaseProvider {
    public static let redirectURL = URL(string: "swiftbuddies://auth-callback")!

    /// Everything Buddies stores lives in this schema of a Supabase project it shares with another app.
    public static let schema = "buddies"

    /// False when the build was generated without the Supabase environment variables. The app
    /// still runs; network-backed screens show their error state instead of crashing.
    public static let isConfigured = configuration != nil

    public static let client: SupabaseClient = {
        let (url, key) = configuration ?? (URL(string: "https://supabase.invalid")!, "missing")
        if configuration == nil {
            debugPrint("Supabase is not configured: run tuist generate with TUIST_SUPABASE_URL and TUIST_SUPABASE_PUBLISHABLE_KEY set.")
        }

        return SupabaseClient(
            supabaseURL: url,
            supabaseKey: key,
            options: SupabaseClientOptions(
                db: .init(schema: schema),
                auth: .init(
                    redirectToURL: redirectURL,
                    emitLocalSessionAsInitialSession: true
                )
            )
        )
    }()

    private static var configuration: (URL, String)? {
        let info = Bundle.main.infoDictionary ?? [:]
        guard
            let urlString = info["SUPABASE_URL"] as? String,
            let url = URL(string: urlString),
            url.host() != nil,
            let key = info["SUPABASE_PUBLISHABLE_KEY"] as? String,
            !key.isEmpty
        else { return nil }
        return (url, key)
    }
}
