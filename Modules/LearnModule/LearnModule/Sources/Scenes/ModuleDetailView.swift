//
//  ModuleDetailView.swift
//  Learn
//

import SwiftUI
import Localization

@MainActor
final class ModuleDetailViewModel: ObservableObject {
    @Published private(set) var lessons: [LessonSummary] = []
    @Published private(set) var isLoading = true
    @Published private(set) var failed = false

    private let module: LearningModule
    private let service: any LearnServicing

    init(module: LearningModule, service: any LearnServicing = LearnService()) {
        self.module = module
        self.service = service
    }

    func load() async {
        failed = false
        do {
            lessons = try await service.lessons(in: module.slug)
        } catch {
            debugPrint(error)
            failed = lessons.isEmpty
        }
        isLoading = false
    }
}

struct ModuleDetailView: View {
    let module: LearningModule
    @StateObject private var viewModel: ModuleDetailViewModel
    @ObservedObject private var progress = LearnProgress.shared

    init(module: LearningModule) {
        self.module = module
        _viewModel = StateObject(wrappedValue: ModuleDetailViewModel(module: module))
    }

    var body: some View {
        List {
            Section {
                header
            }

            Section(L.$learn_lessons_header.localized) {
                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else if viewModel.failed {
                    Button(L.$button_try_again.localized) {
                        Task { await viewModel.load() }
                    }
                } else {
                    ForEach(viewModel.lessons) { lesson in
                        NavigationLink(value: lesson) {
                            lessonRow(lesson)
                        }
                    }
                }
            }

            if !module.authors.isEmpty {
                Section(L.$learn_authors_header.localized) {
                    ForEach(module.authors, id: \.self) { author in
                        authorRow(author)
                    }
                }
            }

            if let sourceURL = module.sourceURL {
                Section {
                    Link(destination: sourceURL) {
                        Label(L.$learn_view_on_github.localized, systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                }
            }
        }
        .navigationTitle(module.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: LessonSummary.self) { lesson in
            LessonView(lessons: viewModel.lessons, current: lesson)
        }
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let coverURL = module.coverURL {
                AsyncImage(url: coverURL) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.secondary.opacity(0.1)
                }
                .frame(height: 160)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            Text(module.title)
                .font(.title2.bold())
            if !module.summary.isEmpty {
                Text(module.summary)
                    .foregroundStyle(.secondary)
            }
            HStack {
                LevelBadge(level: module.level)
                ModuleStats(
                    lessonCount: module.lessonCount,
                    minutes: module.estimatedMinutes,
                    completed: progress.completedCount(in: module)
                )
            }
            if !module.tags.isEmpty {
                Text(module.tags.map { "#\($0)" }.joined(separator: " "))
                    .font(.caption)
                    .foregroundStyle(.tint)
            }
        }
        .padding(.vertical, 4)
    }

    private func lessonRow(_ lesson: LessonSummary) -> some View {
        HStack(spacing: 12) {
            Group {
                if progress.isCompleted(lesson) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .accessibilityLabel(L.$learn_lesson_completed.localized)
                } else {
                    Text("\(lesson.position)")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title)
                ModuleStats(lessonCount: nil, minutes: lesson.estimatedMinutes)
            }
        }
    }

    @ViewBuilder
    private func authorRow(_ author: LearningModule.Author) -> some View {
        if let url = author.profileURL {
            Link(destination: url) {
                HStack {
                    Text(author.name).foregroundStyle(.primary)
                    Spacer()
                    Text("@\(author.github ?? "")").foregroundStyle(.secondary)
                }
            }
        } else {
            Text(author.name)
        }
    }
}
