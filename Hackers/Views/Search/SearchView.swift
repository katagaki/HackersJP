//
//  SearchView.swift
//  Hackers
//

import HNKit
import SwiftUI

struct SearchView: View {

    @EnvironmentObject var navigationManager: NavigationManager
    @EnvironmentObject var stories: StoryManager

    @State var query: String = ""
    @State var sort: HNSearchSort = .relevance
    @State var submittedQuery: String = ""
    @State var results: [HNItemLocalizable] = []
    @State var nextPage: Int = 0
    @State var hasMore: Bool = false
    @State var isLoading: Bool = false
    @State var loadFailed: Bool = false
    @State var generation: Int = 0
    @State var presentedURL: PresentedURL?

    var body: some View {
        NavigationStack(path: $navigationManager.searchTabPath) {
            List {
                ForEach(results) { story in
                    StoryListRow(story: story, opensArticleDirectly: story.item.type == "job", open: open)
                }
                if !submittedQuery.isEmpty {
                    footer
                }
            }
            .listStyle(.plain)
            .overlay {
                if submittedQuery.isEmpty {
                    ContentUnavailableView("Search.Empty.Title",
                                           systemImage: "magnifyingglass",
                                           description: Text("Search.Empty.Description"))
                } else if results.isEmpty && !hasMore && !isLoading && !loadFailed {
                    ContentUnavailableView.search(text: submittedQuery)
                }
            }
            .navigationDestination(for: HNItemLocalizable.self) { story in
                StoryView(story: story)
            }
            .navigationTitle("Tab.Search")
            .searchable(text: $query, prompt: Text("Search.Prompt"))
            .searchScopes($sort, activation: .onSearchPresentation) {
                Text("Search.Sort.Relevance").tag(HNSearchSort.relevance)
                Text("Search.Sort.Newest").tag(HNSearchSort.newest)
            }
            .onSubmit(of: .search) {
                startSearch()
            }
            .onChange(of: sort) {
                if !submittedQuery.isEmpty {
                    startSearch()
                }
            }
            .onChange(of: query) { _, newValue in
                if newValue.isEmpty {
                    reset()
                }
            }
        }
        .sheet(item: $presentedURL) { presentedURL in
            SafariView(url: presentedURL.url)
                .ignoresSafeArea()
        }
    }

    @ViewBuilder
    var footer: some View {
        if loadFailed {
            ListFooter(footerMode: .error,
                       footerText: String(localized: "Search.LoadFailed"),
                       retryAction: {
                loadFailed = false
                Task {
                    await loadNextPage()
                }
            })
            .listRowSeparator(.hidden)
        } else if hasMore || isLoading {
            ListFooter(footerMode: .progress,
                       footerText: String(localized: "Search.Searching"))
            .listRowSeparator(.hidden)
            .id(generation * 10_000 + nextPage * 2 + (isLoading ? 1 : 0))
            .onAppear {
                Task {
                    await loadNextPage()
                }
            }
        }
    }

    func startSearch() {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return }
        reset()
        submittedQuery = trimmedQuery
        hasMore = true
    }

    func reset() {
        generation += 1
        submittedQuery = ""
        results = []
        nextPage = 0
        hasMore = false
        isLoading = false
        loadFailed = false
    }

    func loadNextPage() async {
        guard !isLoading, hasMore, !submittedQuery.isEmpty else { return }
        isLoading = true
        let currentGeneration = generation
        do {
            let page = try await HNClient.shared.search(submittedQuery, sort: sort, page: nextPage)
            guard currentGeneration == generation else { return }
            let fetchedStories = await stories.fetchStories(ids: page.ids) { }
            guard currentGeneration == generation else { return }
            let existingIDs = Set(results.map(\.id))
            results.append(contentsOf: fetchedStories.filter { !existingIDs.contains($0.id) })
            nextPage = page.page + 1
            hasMore = page.hasMore
        } catch {
            guard currentGeneration == generation else { return }
            loadFailed = true
        }
        isLoading = false
    }

    func open(_ story: HNItemLocalizable) {
        guard let url = story.articleURL else { return }
        stories.markAsRead(story.id)
        presentedURL = PresentedURL(url: url)
    }
}
