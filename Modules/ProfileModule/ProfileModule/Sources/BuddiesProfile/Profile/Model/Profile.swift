//
//  Profile.swift
//  Profile
//

import Foundation

/// A row of the public `profiles` table.
struct Profile: Decodable, Equatable {
    let id: UUID
    let username: String?
    let fullName: String?
    let avatarURL: URL?
    let githubURL: String?
    let linkedinURL: String?

    enum CodingKeys: String, CodingKey {
        case id, username
        case fullName = "full_name"
        case avatarURL = "avatar_url"
        case githubURL = "github_url"
        case linkedinURL = "linkedin_url"
    }
}

/// Editable fields. Empty strings are sent as `null`.
struct ProfileUpdate: Encodable {
    let username: String?
    let fullName: String?
    let githubURL: String?
    let linkedinURL: String?

    enum CodingKeys: String, CodingKey {
        case username
        case fullName = "full_name"
        case githubURL = "github_url"
        case linkedinURL = "linkedin_url"
    }

    // Encode nils explicitly so clearing a field clears it in the database.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(username, forKey: .username)
        try container.encode(fullName, forKey: .fullName)
        try container.encode(githubURL, forKey: .githubURL)
        try container.encode(linkedinURL, forKey: .linkedinURL)
    }
}
