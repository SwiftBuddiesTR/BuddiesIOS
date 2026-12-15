//
//  ContributorStatsTests.swift
//  ContributorsTests
//

import Foundation
import Testing
@testable import Contributors

struct ContributorStatsTests {
    private func stats(blog: String?) throws -> ContributorStats {
        let blogField = blog.map { "\"\($0)\"" } ?? "null"
        let json = """
        {"login": "octocat", "id": 1, "public_repos": 8, "followers": 10, "following": 2,
         "bio": null, "company": null, "location": null, "name": "The Octocat", "blog": \(blogField),
         "avatar_url": "https://example.com/a.png", "html_url": "https://github.com/octocat"}
        """
        return try JSONDecoder().decode(ContributorStats.self, from: Data(json.utf8))
    }

    @Test func noBlog() throws {
        #expect(try stats(blog: nil).blogURL == nil)
        #expect(try stats(blog: "").blogURL == nil)
    }

    @Test func addsSchemeWhenMissing() throws {
        #expect(try stats(blog: "swiftbuddies.dev").blogURL == URL(string: "https://swiftbuddies.dev"))
    }

    @Test func keepsExistingScheme() throws {
        #expect(try stats(blog: "http://example.com/blog").blogURL == URL(string: "http://example.com/blog"))
    }
}
