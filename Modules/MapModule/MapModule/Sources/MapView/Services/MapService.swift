//
//  MapService.swift
//  Map
//
//  Created by Oğuzhan Abuhanoğlu on 2.12.2024.
//

import Foundation
import Supabase
import Network

/// Events live in Supabase. Row-level security lets anyone read visible events and only
/// signed-in users create, delete, report, or block.
struct MapService {
    private let client: SupabaseClient

    init(client: SupabaseClient = SupabaseProvider.client) {
        self.client = client
    }

    func fetchCategories() async throws -> Categories {
        try await client
            .from("event_categories")
            .select("id,name,color")
            .order("position")
            .execute()
            .value
    }

    /// Upcoming and ongoing events, plus ones that ended in the last day.
    func fetchEvents(categories: Categories) async throws -> [EventModel] {
        let rows: [EventRow] = try await client
            .from("events")
            .select()
            .gte("ends_at", value: Date.now.addingTimeInterval(-24 * 60 * 60))
            .order("starts_at")
            .execute()
            .value

        return rows.compactMap { row in
            guard let category = categories.first(where: { $0.id == row.categoryId }) else { return nil }
            return EventModel(
                uid: row.id.uuidString,
                ownerId: row.ownerId.uuidString,
                category: category,
                name: row.name,
                aboutEvent: row.description,
                startDate: row.startsAt,
                dueDate: row.endsAt,
                latitude: row.latitude,
                longitude: row.longitude
            )
        }
    }

    func createEvent(event: NewEventModel) async throws -> String {
        guard let latitude = event.latitude, let longitude = event.longitude else {
            throw URLError(.badURL)
        }
        let insert = EventInsert(
            categoryId: event.category.id,
            name: event.name,
            description: event.description,
            startsAt: event.startDate,
            endsAt: event.dueDate,
            latitude: latitude,
            longitude: longitude
        )
        let row: EventRow = try await client
            .from("events")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value
        return row.id.uuidString
    }

    func deleteEvent(id: String) async throws {
        try await client.from("events").delete().eq("id", value: id).execute()
    }

    func reportEvent(id: String, reason: String) async throws {
        try await client
            .from("reports")
            .insert(["event_id": id, "reason": reason])
            .execute()
    }

    func blockUser(id: String) async throws {
        try await client
            .from("blocked_users")
            .insert(["blocked_id": id])
            .execute()
    }
}

private struct EventRow: Decodable {
    let id: UUID
    let ownerId: UUID
    let categoryId: String
    let name: String
    let description: String
    let startsAt: Date
    let endsAt: Date
    let latitude: Double
    let longitude: Double

    enum CodingKeys: String, CodingKey {
        case id, name, description, latitude, longitude
        case ownerId = "owner_id"
        case categoryId = "category_id"
        case startsAt = "starts_at"
        case endsAt = "ends_at"
    }
}

private struct EventInsert: Encodable {
    let categoryId: String
    let name: String
    let description: String
    let startsAt: Date
    let endsAt: Date
    let latitude: Double
    let longitude: Double

    enum CodingKeys: String, CodingKey {
        case name, description, latitude, longitude
        case categoryId = "category_id"
        case startsAt = "starts_at"
        case endsAt = "ends_at"
    }
}
