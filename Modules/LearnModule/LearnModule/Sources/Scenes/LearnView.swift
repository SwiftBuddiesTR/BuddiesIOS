//
//  LearnView.swift
//  Learn
//

import SwiftUI
import Localization

@MainActor
final class LearnViewModel: ObservableObject {
    enum State {
        case loading
        case failed
        case loaded([LearningModule])
    }

    @Published private(set) var state: State = .loading
    @Published var searchText = ""
    @Published var level: LearningModule.Level?

    private let service: any LearnServicing
    private var hasLoaded = false

    init(service: any LearnServicing = LearnService()) {
        self.service = service
    }

    var isFiltering: Bool { !searchText.isEmpty || level != nil }

    func filtered(_ modules: [LearningModule]) -> [LearningModule] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        return modules.filter { module in
            (level == nil || module.level == level)
                && (query.isEmpty
                    || module.title.localizedCaseInsensitiveContains(query)
                    || module.summary.localizedCaseInsensitiveContains(query)
                    || module.tags.contains { $0.localizedCaseInsensitiveContains(query) })
        }
    }

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await load()
    }

    func load() async {
        if case .loaded = state {} else { state = .loading }
        do {
            state = .loaded(try await service.modules())
            hasLoaded = true
        } catch {
            debugPrint(error)
            if case .loaded = state { return }
            state = .failed
        }
    }
}

public struct LearnView: View {
    static let contributeURL = URL(string: "https://github.com/SwiftBuddiesTR/BuddiesIOS/tree/dev/content")!

    @StateObject private var viewModel = LearnViewModel()

    public init() {}

    public var body: some View {
        NavigationStack {
            content
                .navigationTitle(L.$learn_title.localized)
                .navigationDestination(for: LearningModule.self) { module in
                    ModuleDetailView(module: module)
                }
                .searchable(text: $viewModel.searchText, prompt: L.$learn_search_prompt.localized)
                .toolbar { levelMenu }
                .task { await viewModel.loadIfNeeded() }
                .refreshable { await viewModel.load() }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            ContentUnavailableView {
                Label(L.$learn_error_title.localized, systemImage: "wifi.exclamationmark")
            } actions: {
                Button(L.$button_try_again.localized) {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.borderedProminent)
            }
        case .loaded(let modules):
            let visible = viewModel.filtered(modules)
            if visible.isEmpty && viewModel.isFiltering {
                ContentUnavailableView.search(text: viewModel.searchText)
            } else if visible.isEmpty {
                ContentUnavailableView {
                    Label(L.$learn_empty_title.localized, systemImage: "books.vertical")
                } description: {
                    L.learn_empty_message
                } actions: {
                    Link(L.$learn_contribute_title.localized, destination: Self.contributeURL)
                }
            } else {
                List {
                    Section {
                        ForEach(visible) { module in
                            NavigationLink(value: module) {
                                ModuleRow(module: module)
                            }
                        }
                    }
                    Section {
                        contributeCard
                    }
                }
            }
        }
    }

    private var contributeCard: some View {
        Link(destination: Self.contributeURL) {
            HStack(spacing: 12) {
                Image(systemName: "square.and.pencil")
                    .font(.title2)
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 4) {
                    L.learn_contribute_title
                        .font(.headline)
                        .foregroundStyle(.primary)
                    L.learn_contribute_message
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var levelMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Picker(L.$learn_filter_level.localized, selection: $viewModel.level) {
                    Text(L.$learn_level_all.localized).tag(LearningModule.Level?.none)
                    ForEach(LearningModule.Level.allCases) { level in
                        Text(level.title).tag(Optional(level))
                    }
                }
            } label: {
                Image(systemName: viewModel.level == nil
                      ? "line.3.horizontal.decrease.circle"
                      : "line.3.horizontal.decrease.circle.fill")
            }
            .accessibilityLabel(L.$learn_filter_level.localized)
        }
    }
}

#Preview {
    LearnView()
}
