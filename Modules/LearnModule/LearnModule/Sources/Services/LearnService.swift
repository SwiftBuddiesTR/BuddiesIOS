//
//  LearnService.swift
//  Learn
//

import Foundation
import Supabase
import Network

/// Where the Learn screens read content from. Lets tests and previews avoid Supabase.
protocol LearnServicing {
    func modules() async throws -> [LearningModule]
    func lessons(in moduleSlug: String) async throws -> [LessonSummary]
    func lesson(_ summary: LessonSummary) async throws -> Lesson
}

/// Reads learning content that the content-sync Edge Function keeps in sync with `content/` on GitHub.
struct LearnService: LearnServicing {
    private let client: SupabaseClient

    init(client: SupabaseClient = SupabaseProvider.client) {
        self.client = client
    }

    func modules() async throws -> [LearningModule] {
        try await client
            .from("modules")
            .select(LearningModule.columns)
            .order("position")
            .execute()
            .value
    }

    func lessons(in moduleSlug: String) async throws -> [LessonSummary] {
        try await client
            .from("lessons")
            .select(LessonSummary.columns)
            .eq("module_slug", value: moduleSlug)
            .order("position")
            .execute()
            .value
    }

    func lesson(_ summary: LessonSummary) async throws -> Lesson {
        try await client
            .from("lessons")
            .select(Lesson.columns)
            .eq("module_slug", value: summary.moduleSlug)
            .eq("slug", value: summary.slug)
            .single()
            .execute()
            .value
    }
}
