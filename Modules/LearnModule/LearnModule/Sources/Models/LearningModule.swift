//
//  LearningModule.swift
//  Learn
//

import Foundation

struct LearningModule: Decodable, Identifiable, Hashable {
    struct Author: Decodable, Hashable {
        let name: String
        let github: String?

        var profileURL: URL? {
            github.flatMap { URL(string: "https://github.com/\($0)") }
        }
    }

    enum Level: String, Decodable, CaseIterable, Identifiable {
        case beginner, intermediate, advanced
        var id: String { rawValue }
    }

    let slug: String
    let title: String
    let summary: String
    let level: Level
    let tags: [String]
    let authors: [Author]
    let coverURL: URL?
    let lessonCount: Int
    let estimatedMinutes: Int
    let sourceURL: URL?

    var id: String { slug }

    enum CodingKeys: String, CodingKey {
        case slug, title, summary, level, tags, authors
        case coverURL = "cover_url"
        case lessonCount = "lesson_count"
        case estimatedMinutes = "estimated_minutes"
        case sourceURL = "source_url"
    }

    static let columns = "slug,title,summary,level,tags,authors,cover_url,lesson_count,estimated_minutes,source_url"
}

struct LessonSummary: Decodable, Identifiable, Hashable {
    let moduleSlug: String
    let slug: String
    let position: Int
    let title: String
    let estimatedMinutes: Int

    var id: String { "\(moduleSlug)/\(slug)" }

    enum CodingKeys: String, CodingKey {
        case slug, position, title
        case moduleSlug = "module_slug"
        case estimatedMinutes = "estimated_minutes"
    }

    static let columns = "module_slug,slug,position,title,estimated_minutes"
}

struct Lesson: Decodable {
    let title: String
    let bodyMarkdown: String
    let sourceURL: URL?

    enum CodingKeys: String, CodingKey {
        case title
        case bodyMarkdown = "body_md"
        case sourceURL = "source_url"
    }

    static let columns = "title,body_md,source_url"
}
