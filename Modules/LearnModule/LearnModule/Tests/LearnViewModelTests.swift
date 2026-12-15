//
//  LearnViewModelTests.swift
//  LearnTests
//

import Foundation
import Testing
@testable import Learn

@MainActor
struct LearnViewModelTests {
    private let modules: [LearningModule] = [
        .fixture(slug: "swift-optionals", title: "Swift Optionals", summary: "What ? and ! mean.", tags: ["swift"]),
        .fixture(slug: "swiftui-state", title: "State in SwiftUI", level: .intermediate, tags: ["swiftui"]),
        .fixture(slug: "concurrency", title: "Structured Concurrency", level: .advanced, tags: ["async"])
    ]

    private func loadedModules(_ viewModel: LearnViewModel) -> [LearningModule]? {
        if case .loaded(let modules) = viewModel.state { return modules }
        return nil
    }

    @Test func loadsModules() async {
        let viewModel = LearnViewModel(service: StubLearnService(modulesResult: .success(modules)))
        await viewModel.load()
        #expect(loadedModules(viewModel)?.map(\.slug) == modules.map(\.slug))
    }

    @Test func failsWhenNothingLoaded() async {
        let viewModel = LearnViewModel(service: StubLearnService(modulesResult: .failure(URLError(.notConnectedToInternet))))
        await viewModel.load()
        guard case .failed = viewModel.state else {
            Issue.record("Expected .failed, got \(viewModel.state)")
            return
        }
    }

    @Test func searchMatchesTitleSummaryAndTags() {
        let viewModel = LearnViewModel(service: StubLearnService())
        viewModel.searchText = "state"
        #expect(viewModel.filtered(modules).map(\.slug) == ["swiftui-state"])
        viewModel.searchText = "mean"
        #expect(viewModel.filtered(modules).map(\.slug) == ["swift-optionals"])
        viewModel.searchText = "ASYNC"
        #expect(viewModel.filtered(modules).map(\.slug) == ["concurrency"])
    }

    @Test func levelFilterCombinesWithSearch() {
        let viewModel = LearnViewModel(service: StubLearnService())
        viewModel.level = .intermediate
        #expect(viewModel.filtered(modules).map(\.slug) == ["swiftui-state"])
        viewModel.searchText = "optional"
        #expect(viewModel.filtered(modules).isEmpty)
        #expect(viewModel.isFiltering)
    }

    @Test func blankSearchShowsEverything() {
        let viewModel = LearnViewModel(service: StubLearnService())
        viewModel.searchText = "   "
        #expect(viewModel.filtered(modules).count == modules.count)
    }
}
