//
//  LearnProgress.swift
//  Learn
//

import Foundation

/// Lessons the person has finished. Kept on device only: progress works without an account
/// and nothing about it leaves the phone.
@MainActor
final class LearnProgress: ObservableObject {
    static let shared = LearnProgress()

    @Published private(set) var completedLessonIDs: Set<String>

    private let defaults: UserDefaults
    private static let key = "learn.completedLessons"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        completedLessonIDs = Set(defaults.stringArray(forKey: Self.key) ?? [])
    }

    func isCompleted(_ lesson: LessonSummary) -> Bool {
        completedLessonIDs.contains(lesson.id)
    }

    /// Capped at the module's lesson count, since lessons can be renamed or removed upstream.
    func completedCount(in module: LearningModule) -> Int {
        let prefix = "\(module.slug)/"
        return min(completedLessonIDs.filter { $0.hasPrefix(prefix) }.count, module.lessonCount)
    }

    func markCompleted(_ lesson: LessonSummary) {
        guard completedLessonIDs.insert(lesson.id).inserted else { return }
        defaults.set(completedLessonIDs.sorted(), forKey: Self.key)
    }
}
