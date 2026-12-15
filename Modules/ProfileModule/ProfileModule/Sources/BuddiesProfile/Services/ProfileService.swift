//
//  ProfileService.swift
//  Profile
//

import Foundation
import Supabase
import Network

struct ProfileService {
    private let client: SupabaseClient

    init(client: SupabaseClient = SupabaseProvider.client) {
        self.client = client
    }

    func profile(id: UUID) async throws -> Profile {
        try await client
            .from("profiles")
            .select()
            .eq("id", value: id)
            .single()
            .execute()
            .value
    }

    func update(id: UUID, with update: ProfileUpdate) async throws {
        try await client
            .from("profiles")
            .update(update)
            .eq("id", value: id)
            .execute()
    }
}
