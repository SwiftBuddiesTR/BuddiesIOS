//
//  ContributorsRequestTests.swift
//  ContributorsTests
//

import Foundation
import Testing
@testable import Contributors

struct ContributorsRequestTests {
    private func contributor(login: String, type: String?) throws -> ContributorsRequest.GitHubContributorResponse {
        let typeField = type.map { #", "type": "\#($0)""# } ?? ""
        let json = """
        {"login": "\(login)", "id": 1, "avatar_url": "https://example.com/a.png",
         "html_url": "https://github.com/\(login)", "contributions": 3\(typeField)}
        """
        return try JSONDecoder().decode(ContributorsRequest.GitHubContributorResponse.self, from: Data(json.utf8))
    }

    @Test func peopleAreNotBots() throws {
        #expect(try !contributor(login: "darkbringer1", type: "User").isBot)
    }

    @Test func detectsBotsByType() throws {
        #expect(try contributor(login: "renovate", type: "Bot").isBot)
    }

    @Test func detectsBotsByLogin() throws {
        #expect(try contributor(login: "dependabot[bot]", type: nil).isBot)
    }
}
