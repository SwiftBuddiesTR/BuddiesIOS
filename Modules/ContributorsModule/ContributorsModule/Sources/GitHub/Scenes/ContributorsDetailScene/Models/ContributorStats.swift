//
//  File.swift
//  SwiftBuddiesMain
//
//  Created by dogukaan on 16.12.2024.
//  Copyright © 2024 SwiftBuddies. All rights reserved.
//

import Foundation

struct ContributorStats: Codable {
    let login: String
    let id: Int
    let publicRepos: Int
    let followers: Int
    let following: Int
    let bio: String?
    let company: String?
    let location: String?
    let name: String?
    let blog: String?
    let avatarURL: String
    let htmlURL: String
    
    /// GitHub returns `""` when no blog is set, and often stores it without a scheme (`example.com`).
    var blogURL: URL? {
        guard let blog = blog?.trimmingCharacters(in: .whitespaces), !blog.isEmpty else { return nil }
        return URL(string: blog.contains("://") ? blog : "https://\(blog)")
    }
    
    enum CodingKeys: String, CodingKey {
        case login, id, followers, following, bio, company, location, name, blog
        case publicRepos = "public_repos"
        case avatarURL = "avatar_url"
        case htmlURL = "html_url"
    }
} 
