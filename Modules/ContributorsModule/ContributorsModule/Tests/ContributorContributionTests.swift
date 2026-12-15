//
//  ContributorContributionTests.swift
//  ContributorsTests
//

import Foundation
import Testing
@testable import Contributors

struct ContributorContributionTests {
    private func decode(_ json: String) throws -> ContributorContribution {
        try JSONDecoder().decode(ContributorContribution.self, from: Data(json.utf8))
    }

    private func event(type: String, createdAt: String = "2025-03-02T18:13:30Z", ref: String? = nil) -> String {
        """
        {
          "id": "42",
          "type": "\(type)",
          "repo": { "name": "SwiftBuddiesTR/BuddiesIOS", "url": "https://api.github.com/repos/SwiftBuddiesTR/BuddiesIOS" },
          "created_at": "\(createdAt)",
          "payload": { "ref": \(ref.map { "\"\($0)\"" } ?? "null") }
        }
        """
    }

    @Test func decodesKnownEventTypes() throws {
        #expect(try decode(event(type: "PushEvent")).type == .push)
        #expect(try decode(event(type: "PullRequestReviewEvent")).type == .pullRequestReview)
        #expect(try decode(event(type: "GollumEvent")).type == .gollum)
    }

    @Test func keepsUnknownEventTypes() throws {
        let contribution = try decode(event(type: "DiscussionEvent"))
        #expect(contribution.type == .other("DiscussionEvent"))
        #expect(contribution.title == "Discussion in SwiftBuddiesTR/BuddiesIOS")
    }

    @Test func roundTripsEventType() throws {
        let contribution = try decode(event(type: "ForkEvent"))
        let encoded = try JSONEncoder().encode(contribution)
        #expect(try JSONDecoder().decode(ContributorContribution.self, from: encoded).type == .fork)
    }

    @Test func parsesCreatedDate() throws {
        let contribution = try decode(event(type: "PushEvent", createdAt: "2025-03-02T18:13:30Z"))
        #expect(contribution.createdDate == Date(timeIntervalSince1970: 1_740_939_210))
    }

    @Test func toleratesMalformedCreatedDate() throws {
        #expect(try decode(event(type: "PushEvent", createdAt: "yesterday")).createdDate == nil)
    }

    @Test func titleIncludesRef() throws {
        let contribution = try decode(event(type: "CreateEvent", ref: "feature/map"))
        #expect(contribution.title == "Created feature/map in SwiftBuddiesTR/BuddiesIOS")
    }
}
