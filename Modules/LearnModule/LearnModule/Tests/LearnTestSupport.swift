//
//  LearnTestSupport.swift
//  LearnTests
//

import Foundation
@testable import Learn

struct StubLearnService: LearnServicing {
    var modulesResult: Result<[LearningModule], Error> = .success([])
    var lessonsResult: Result<[LessonSummary], Error> = .success([])
    var lessonResult: Result<Lesson, Error> = .failure(URLError(.badServerResponse))

    func modules() async throws -> [LearningModule] { try modulesResult.get() }
    func lessons(in moduleSlug: String) async throws -> [LessonSummary] { try lessonsResult.get() }
    func lesson(_ summary: LessonSummary) async throws -> Lesson { try lessonResult.get() }
}

extension LearningModule {
    static func fixture(
        slug: String,
        title: String,
        summary: String = "",
        level: Level = .beginner,
        tags: [String] = []
    ) -> LearningModule {
        let json: [String: Any] = [
            "slug": slug,
            "title": title,
            "summary": summary,
            "level": level.rawValue,
            "tags": tags,
            "authors": [],
            "lesson_count": 2,
            "estimated_minutes": 10
        ]
        let data = try! JSONSerialization.data(withJSONObject: json)
        return try! JSONDecoder().decode(LearningModule.self, from: data)
    }
}
