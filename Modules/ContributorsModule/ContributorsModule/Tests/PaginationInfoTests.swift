//
//  PaginationInfoTests.swift
//  ContributorsTests
//

import Testing
@testable import Contributors

struct PaginationInfoTests {
    @Test func canLoadFirstPage() {
        #expect(PaginationInfo().canLoadMore)
    }

    @Test func cannotLoadWhileFetching() {
        var info = PaginationInfo()
        info.nextPage()
        #expect(!info.canLoadMore)
    }

    @Test func loadsAgainAfterAFullPage() {
        var info = PaginationInfo()
        info.nextPage()
        info.totalCount = 30
        info.isFetching = false
        #expect(info.canLoadMore)
    }

    @Test func stopsAfterAShortPage() {
        var info = PaginationInfo()
        info.nextPage()
        info.totalCount = 12
        info.isFetching = false
        #expect(!info.canLoadMore)
    }

    @Test func stopsAtGitHubEventLimit() {
        var info = PaginationInfo()
        for _ in 0..<10 {
            info.nextPage()
            info.isFetching = false
        }
        info.totalCount = 300
        #expect(!info.canLoadMore)
    }

    @Test func resetStartsOver() {
        var info = PaginationInfo()
        info.nextPage()
        info.totalCount = 5
        info.reset()
        #expect(info.currentPage == 0)
        #expect(info.canLoadMore)
    }
}
