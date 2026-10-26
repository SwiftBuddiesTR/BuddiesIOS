//
//  SupabaseProvider.swift
//  Network
//

import Foundation
import Supabase

/// Shared Supabase client. URL and publishable key come from the app's Info.plist (see Project.swift).
public enum SupabaseProvider {
    public static let redirectURL = URL(string: "swiftbuddies://auth-callback")!

    public static let client: SupabaseClient = {
        let info = Bundle.main.infoDictionary ?? [:]
        guard
            let urlString = info["SUPABASE_URL"] as? String,
            let url = URL(string: urlString),
            let key = info["SUPABASE_PUBLISHABLE_KEY"] as? String,
            !key.isEmpty
        else {
            fatalError("Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in the app target's infoPlist (Project.swift).")
        }

        return SupabaseClient(
            supabaseURL: url,
            supabaseKey: key,
            options: SupabaseClientOptions(
                auth: .init(
                    redirectToURL: redirectURL,
                    emitLocalSessionAsInitialSession: true
                )
            )
        )
    }()
}
