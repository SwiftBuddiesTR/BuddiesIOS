//
//  Location.swift
//  Map
//
//  Created by Oğuzhan Abuhanoğlu on 12.05.2024.

import Foundation
import SwiftData

@Model
public class EventModel: Identifiable {
    public var id: String
    var ownerId: String
    var category: Category
    var name: String
    var aboutEvent: String
    var startDate: Date
    var dueDate: Date
    var latitude: Double
    var longitude: Double

    
    init(
        uid: String,
        ownerId: String = "",
        category: Category,
        name: String,
        aboutEvent: String,
        startDate: Date,
        dueDate: Date,
        latitude: Double,
        longitude: Double
    ) {
        self.id = uid
        self.ownerId = ownerId
        self.category = category
        self.name = name
        self.aboutEvent = aboutEvent
        self.startDate = startDate
        self.dueDate = dueDate
        self.latitude = latitude
        self.longitude = longitude
    }
}

struct NewEventModel: Hashable, Codable {
    var category: Category
    var name: String
    var description: String
    var startDate: Date
    var dueDate: Date
    var latitude: Double?
    var longitude: Double?
}

typealias Categories = [Category]

public struct Category: Identifiable, Codable, Hashable {
    /// Matches `event_categories.id` in Supabase.
    public let id: String
    let name: String
    let color: String
    
    init(id: String, name: String, color: String) {
        self.id = id
        self.name = name
        self.color = color
    }
}

// For previews
extension Category {
    /// Client-side filter option; not stored in the database.
    static let all = Category(id: "all", name: "All", color: "#FFFFFF")
    static let mock: Category = Categories.mock[1]
}

extension Categories {
    static let mock: Categories = [
        .all,
        Category(id: "meeting", name: "Meeting", color: "#FF0000"),
        Category(id: "study-buddy", name: "Study Buddy", color: "#FF8C00"),
        Category(id: "places-to-work", name: "Places to Work", color: "#006400"),
        Category(id: "swiftbuddies-event", name: "SwiftBuddies Event", color: "#0000FF")
    ]
}
