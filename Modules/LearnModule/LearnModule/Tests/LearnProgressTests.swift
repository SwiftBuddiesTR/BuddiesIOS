//
//  LearnProgressTests.swift
//  LearnTests
//

import Foundation
import Testing
@testable import Learn

@MainActor
struct LearnProgressTests {
    private let defaults: UserDefaults = {
        let suite = "LearnProgressTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }()

    private func lesson(_ module: String, _ slug: String) throws -> LessonSummary {
        let json = #"{"module_slug": "\#(module)", "slug": "\#(slug)", "position": 1, "title": "T", "estimated_minutes": 5}"#
        return try JSONDecoder().decode(LessonSummary.self, from: Data(json.utf8))
    }

    @Test func startsEmpty() throws {
        let progress = LearnProgress(defaults: defaults)
        #expect(try !progress.isCompleted(lesson("swift-optionals", "01-what-is-an-optional")))
    }

    @Test func persistsCompletedLessons() throws {
        let first = LearnProgress(defaults: defaults)
        first.markCompleted(try lesson("swift-optionals", "01-what-is-an-optional"))

        let reloaded = LearnProgress(defaults: defaults)
        #expect(try reloaded.isCompleted(lesson("swift-optionals", "01-what-is-an-optional")))
    }

    @Test func countsPerModuleAndCapsAtLessonCount() throws {
        let progress = LearnProgress(defaults: defaults)
        for slug in ["01", "02", "03"] {
            progress.markCompleted(try lesson("swift-optionals", slug))
        }
        progress.markCompleted(try lesson("swift-optionals-advanced", "01"))

        // The fixture module has two lessons.
        #expect(progress.completedCount(in: .fixture(slug: "swift-optionals", title: "Optionals")) == 2)
        #expect(progress.completedCount(in: .fixture(slug: "swiftui-state", title: "State")) == 0)
    }

    @Test func markingTwiceIsHarmless() throws {
        let progress = LearnProgress(defaults: defaults)
        let finished = try lesson("swift-optionals", "02-unwrapping")
        progress.markCompleted(finished)
        progress.markCompleted(finished)
        #expect(progress.completedLessonIDs == ["swift-optionals/02-unwrapping"])
    }
}
