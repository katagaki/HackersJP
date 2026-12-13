//
//  StoriesView.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/22.
//

import Alamofire
import MLKitTranslate
import SwiftUI

struct StoriesView: View {

    @EnvironmentObject var navigationManager: NavigationManager
    @EnvironmentObject var stories: StoryManager
    @EnvironmentObject var settings: SettingsManager

    let translator = Translator.translator(
        options: TranslatorOptions(sourceLanguage: .english,
                                   targetLanguage: .japanese))

    @State var state: ViewState = .initialized
    @State var type: HNStoryType
    @State var storyIDs: [Int] = []
    @State var displayedStories: [HNItemLocalizable] = []
    @State var presentedURL: PresentedURL?
    @State var footerMode: FooterDisplayMode = .progress
    @State var footerText: String = String(localized: "Loading.Preparing")
    @State var footerCurrent: Int = 0
    @State var footerTotal: Int = 0
    @State var currentPage: Int = 0
    @State var loadGeneration: Int = 0

    var body: some View {
        navigationStack()
            .task {
                if state == .initialized {
                    await initialLoad()
                }
            }
            .sheet(item: $presentedURL) { presentedURL in
                SafariView(url: presentedURL.url)
                    .ignoresSafeArea()
            }
            .onChange(of: settings.feedSort) { _, newValue in
                if type.isFeed {
                    type = newValue
                    Task {
                        await refreshAll()
                    }
                }
            }
            .onChange(of: settings.pageStoryCount) { _, _ in
                Task {
                    await refreshAll()
                }
            }
    }

    func initialLoad() async {
        do {
            try await downloadTranslationModel()
            await refreshAll()
        } catch {
            footerMode = .error
            footerText = error.localizedDescription
            state = .initialized
        }
    }

    func refreshAll() async {
        loadGeneration += 1
        let generation = loadGeneration
        do {
            state = .loadingInitialData
            try await refreshStoryIDs()
            guard generation == loadGeneration else { return }
            displayedStories.removeAll()
            currentPage = 0
            await refreshStories(forPage: currentPage, generation: generation)
            guard generation == loadGeneration else { return }
            state = .readyForInteraction
        } catch {
            guard generation == loadGeneration else { return }
            footerMode = .error
            footerText = error.localizedDescription
            state = .initialized
        }
    }

    func refreshStoryIDs() async throws {
        setFooter(String(localized: "Loading.Stories"), .progress, 0, 0)
        let jsonURL = "\(apiEndpoint)/\(type.jsonName).json"
        storyIDs = try await AF.request(jsonURL, method: .get)
            .serializingDecodable([Int].self,
                                  decoder: JSONDecoder()).value
    }

    func refreshStories(forPage page: Int, generation: Int) async {
        let currentStartingIndex = page * settings.pageStoryCount
        let lastPageToFetch = min(storyIDs.count, currentStartingIndex + settings.pageStoryCount)
        guard currentStartingIndex < lastPageToFetch else { return }
        let idsToFetch = Array(storyIDs[currentStartingIndex..<lastPageToFetch])
        setFooter(String(localized: "Loading.StoryContents"), .progress, 0, idsToFetch.count)
        let newlyFetchedStories = await stories.fetchStories(ids: idsToFetch,
                                                             translator: translator,
                                                             translationService: settings.translationService) {
            Task { @MainActor in
                footerCurrent += 1
            }
        }
        guard generation == loadGeneration else { return }
        let existingIDs = Set(displayedStories.map(\.id))
        displayedStories.append(contentsOf: newlyFetchedStories.filter { !existingIDs.contains($0.id) })
    }

    func loadNextPage() async {
        guard !storyIDs.isEmpty, state == .readyForInteraction, currentPage < totalNumberOfPages() - 1 else {
            return
        }
        let generation = loadGeneration
        state = .loadingIntermediaryData
        currentPage += 1
        await refreshStories(forPage: currentPage, generation: generation)
        if generation == loadGeneration {
            state = .readyForInteraction
        }
    }

    func downloadTranslationModel() async throws {
        if settings.translationService == 0 {
            setFooter(String(localized: "Loading.TranslationModel"), .progress, 0, 0)
            try await translator.downloadModelIfNeeded()
        }
    }

    func setFooter(_ text: String, _ mode: FooterDisplayMode, _ current: Int, _ total: Int) {
        footerMode = mode
        footerText = text
        footerCurrent = current
        footerTotal = total
    }

    func totalNumberOfPages() -> Int {
        return Int(ceil(Double(storyIDs.count) / Double(settings.pageStoryCount)))
    }

    func open(_ story: HNItemLocalizable) {
        guard let url = story.articleURL(translated: settings.opensTranslatedArticles) else { return }
        stories.markAsRead(story.id)
        presentedURL = PresentedURL(url: url)
    }

    @ViewBuilder
    func navigationStack() -> some View {
        switch type {
        case .show:
            NavigationStack(path: $navigationManager.showTabPath) {
                storyList()
            }
        case .job:
            NavigationStack(path: $navigationManager.jobsTabPath) {
                storyList()
            }
        default:
            NavigationStack(path: $navigationManager.feedTabPath) {
                storyList()
            }
        }
    }

    @ViewBuilder
    func storyList() -> some View {
        List {
            ForEach(displayedStories) { story in
                Group {
                    if type == .job, story.item.url != nil {
                        Button {
                            open(story)
                        } label: {
                            StoryItemRow(story: story)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    } else {
                        NavigationLink(value: story) {
                            StoryItemRow(story: story)
                        }
                    }
                }
                .contextMenu {
                    storyContextMenu(story)
                }
                .swipeActions(edge: .leading) {
                    if story.item.url != nil {
                        Button {
                            open(story)
                        } label: {
                            Label("Story.OpenArticle", systemImage: "safari")
                        }
                        .tint(.accent)
                    }
                }
                .swipeActions(edge: .trailing) {
                    ShareLink(item: story.hackerNewsURL) {
                        Label("Story.ShareThread", systemImage: "square.and.arrow.up")
                    }
                    .tint(.blue)
                }
            }
            if storyIDs.isEmpty || currentPage < totalNumberOfPages() - 1 || state != .readyForInteraction {
                ListFooter(footerMode: footerMode,
                           footerText: footerText,
                           footerCurrent: footerCurrent,
                           footerTotal: footerTotal,
                           retryAction: {
                    Task {
                        await initialLoad()
                    }
                })
                .listRowSeparator(.hidden)
                .id(currentPage * 2 + (state == .readyForInteraction ? 1 : 0))
                .task {
                    await loadNextPage()
                }
            }
        }
        .listStyle(.plain)
        .navigationDestination(for: HNItemLocalizable.self, destination: { story in
            StoryView(story: story)
        })
        .refreshable {
            if state == .readyForInteraction || state == .initialized {
                await refreshAll()
            }
        }
        .toolbar {
            if type.isFeed {
                ToolbarItem(placement: .topBarLeading) {
                    sortMenu
                }
            }
            if #available(iOS 26.0, *) {
                ToolbarItem(placement: .topBarTrailing) {
                    translateBanner
                }
                .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    translateBanner
                }
            }
        }
        .navigationTitle(type.viewTitle)
        .modifier(NavigationSubtitle(subtitle: type.isFeed ? type.sortTitle : nil))
    }

    @ViewBuilder
    var translateBanner: some View {
        if settings.translationService == 0 && settings.titleLanguage == 0 {
            Image("TranslateBanner")
        }
    }

    var sortMenu: some View {
        Menu {
            Picker(selection: $settings.feedSort) {
                ForEach(HNStoryType.feedSorts, id: \.self) { sort in
                    Label(sort.sortTitle, systemImage: sort.sortSymbol)
                        .tag(sort)
                }
            } label: {
                Text("More.Feed.Sort")
            }
        } label: {
            Label("More.Feed.Sort", systemImage: "line.3.horizontal.decrease")
        }
    }

    @ViewBuilder
    func storyContextMenu(_ story: HNItemLocalizable) -> some View {
        if story.item.url != nil {
            Button {
                open(story)
            } label: {
                Label("Story.OpenArticle", systemImage: "safari")
            }
            if let url = story.articleURL(translated: false) {
                ShareLink(item: url) {
                    Label("Story.ShareArticle", systemImage: "square.and.arrow.up")
                }
            }
        }
        ShareLink(item: story.hackerNewsURL) {
            Label("Story.ShareThread", systemImage: "bubble.left.and.text.bubble.right")
        }
        Button {
            UIPasteboard.general.url = story.articleURL(translated: false) ?? story.hackerNewsURL
        } label: {
            Label("Shared.CopyLink", systemImage: "link")
        }
    }
}

struct NavigationSubtitle: ViewModifier {
    var subtitle: String?

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), let subtitle {
            content.navigationSubtitle(subtitle)
        } else {
            content
        }
    }
}
