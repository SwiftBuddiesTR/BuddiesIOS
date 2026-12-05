//
//  LessonView.swift
//  Learn
//

import SwiftUI
import MarkdownUI
import Localization

@MainActor
final class LessonViewModel: ObservableObject {
    @Published private(set) var lesson: Lesson?
    @Published private(set) var failed = false

    private let summary: LessonSummary
    private let service: any LearnServicing

    init(summary: LessonSummary, service: any LearnServicing = LearnService()) {
        self.summary = summary
        self.service = service
    }

    func load() async {
        failed = false
        do {
            lesson = try await service.lesson(summary)
        } catch {
            debugPrint(error)
            failed = lesson == nil
        }
    }
}

struct LessonView: View {
    let lessons: [LessonSummary]
    let current: LessonSummary
    @StateObject private var viewModel: LessonViewModel
    @ObservedObject private var progress = LearnProgress.shared

    init(lessons: [LessonSummary], current: LessonSummary) {
        self.lessons = lessons
        self.current = current
        _viewModel = StateObject(wrappedValue: LessonViewModel(summary: current))
    }

    private var next: LessonSummary? {
        guard let index = lessons.firstIndex(of: current), index + 1 < lessons.count else { return nil }
        return lessons[index + 1]
    }

    var body: some View {
        Group {
            if let lesson = viewModel.lesson {
                ScrollView {
                    // Lazy so the end marker only appears once the reader scrolls to it.
                    LazyVStack(alignment: .leading, spacing: 24) {
                        Text(lesson.title)
                            .font(.largeTitle.bold())
                        Markdown(lesson.bodyMarkdown)
                            .markdownTheme(.gitHub)
                            .textSelection(.enabled)
                        Color.clear
                            .frame(height: 1)
                            .onAppear { progress.markCompleted(current) }
                        if let next {
                            NavigationLink(value: next) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        L.learn_next_lesson
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        Text(next.title)
                                            .font(.headline)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }
                                .padding()
                                .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
                .toolbar {
                    if let sourceURL = lesson.sourceURL {
                        ToolbarItem(placement: .topBarTrailing) {
                            Link(destination: sourceURL) {
                                Image(systemName: "square.and.pencil")
                            }
                            .accessibilityLabel(L.$learn_suggest_edit.localized)
                        }
                    }
                }
            } else if viewModel.failed {
                ContentUnavailableView {
                    Label(L.$alert_error_generic.localized, systemImage: "exclamationmark.triangle")
                } actions: {
                    Button(L.$button_try_again.localized) {
                        Task { await viewModel.load() }
                    }
                }
            } else {
                ProgressView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }
}
