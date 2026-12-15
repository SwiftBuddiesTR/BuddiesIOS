//
//  LearningModuleDecodingTests.swift
//  LearnTests
//

import Foundation
import Testing
@testable import Learn

struct LearningModuleDecodingTests {
    @Test func decodesSupabaseRow() throws {
        let json = """
        {
          "slug": "swift-optionals",
          "title": "Swift Optionals",
          "summary": "What ? and ! mean.",
          "level": "beginner",
          "tags": ["swift", "basics"],
          "authors": [{ "name": "Doğukaan", "github": "darkbringer1" }, { "name": "Guest", "github": null }],
          "cover_url": null,
          "lesson_count": 2,
          "estimated_minutes": 12,
          "source_url": "https://github.com/SwiftBuddiesTR/BuddiesIOS/tree/dev/content/modules/swift-optionals"
        }
        """
        let module = try JSONDecoder().decode(LearningModule.self, from: Data(json.utf8))
        #expect(module.id == "swift-optionals")
        #expect(module.level == .beginner)
        #expect(module.lessonCount == 2)
        #expect(module.coverURL == nil)
        #expect(module.authors.first?.profileURL == URL(string: "https://github.com/darkbringer1"))
        #expect(module.authors.last?.profileURL == nil)
    }

    @Test func rejectsUnknownLevel() {
        let json = #"{"slug": "x", "title": "X", "summary": "", "level": "expert", "tags": [], "authors": [], "lesson_count": 1, "estimated_minutes": 1}"#
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(LearningModule.self, from: Data(json.utf8))
        }
    }

    @Test func lessonSummaryIDIsScopedToModule() throws {
        let json = #"{"module_slug": "swift-optionals", "slug": "02-unwrapping", "position": 2, "title": "Unwrapping", "estimated_minutes": 7}"#
        let lesson = try JSONDecoder().decode(LessonSummary.self, from: Data(json.utf8))
        #expect(lesson.id == "swift-optionals/02-unwrapping")
    }

    @Test func decodesLessonBody() throws {
        let json = ##"{"title": "Unwrapping", "body_md": "# Unwrapping\n\nUse `if let`.", "source_url": null}"##
        let lesson = try JSONDecoder().decode(Lesson.self, from: Data(json.utf8))
        #expect(lesson.bodyMarkdown.hasPrefix("# Unwrapping"))
        #expect(lesson.sourceURL == nil)
    }
}
