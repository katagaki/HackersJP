//
//  StoryView.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/25.
//

import MLKitTranslate
import SwiftUI

struct StoryView: View {

    @EnvironmentObject var settings: SettingsManager
    @EnvironmentObject var stories: StoryManager

    let translator = Translator.translator(
        options: TranslatorOptions(sourceLanguage: .english,
                                   targetLanguage: .japanese))

    let commentPageSize = 10

    @State var story: HNItemLocalizable
    @State var comments: [FlatComment] = []
    @State var collapsedCommentIDs: Set<Int> = []
    @State var toggledTranslationIDs: Set<Int> = []
    @State var loadedRootCount: Int = 0
    @State var isLoadingComments: Bool = false
    @State var hasStartedLoading: Bool = false
    @State var commentLoadFailed: Bool = false
    @State var fetchedCommentCount: Int = 0
    @State var loadGeneration: Int = 0
    @State var presentedURL: PresentedURL?

    var rootCommentIDs: [Int] {
        story.item.kids ?? []
    }

    var hasMoreComments: Bool {
        loadedRootCount < rootCommentIDs.count
    }

    var visibleComments: [(comment: FlatComment, hiddenReplyCount: Int)] {
        var result: [(comment: FlatComment, hiddenReplyCount: Int)] = []
        var collapsedIndex: Int?
        for comment in comments {
            if let index = collapsedIndex {
                if comment.depth > result[index].comment.depth {
                    result[index].hiddenReplyCount += 1
                    continue
                }
                collapsedIndex = nil
            }
            result.append((comment, 0))
            if collapsedCommentIDs.contains(comment.id) {
                collapsedIndex = result.count - 1
            }
        }
        return result
    }

    var body: some View {
        List {
            header
            actions
                .listRowInsets(EdgeInsets())
            commentList
        }
        .listStyle(.plain)
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "http" || url.scheme == "https" {
                presentedURL = PresentedURL(url: url)
                return .handled
            }
            return .systemAction
        })
        .task {
            stories.markAsRead(story.id)
            if !hasStartedLoading {
                hasStartedLoading = true
                await loadNextCommentPage()
            }
        }
        .refreshable {
            await refresh()
        }
        .sensoryFeedback(.selection, trigger: collapsedCommentIDs)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                threadMenu
            }
            if #available(iOS 26.0, *) {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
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
        .sheet(item: $presentedURL) { presentedURL in
            SafariView(url: presentedURL.url)
                .ignoresSafeArea()
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle("Story.Title")
    }

    var header: some View {
        VStack(alignment: .leading, spacing: 8.0) {
            if let hostname = story.hostname() {
                HStack(alignment: .center, spacing: 6.0) {
                    FaviconView(faviconURL: story.faviconURL, size: 16.0)
                    Text(hostname)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Text(story.displayTitle(translated: settings.titleLanguage == 0))
                .font(.title3.weight(.semibold))
                .layoutPriority(1)
                .textSelection(.enabled)
            StoryMetadataView(story: story, showsAuthor: true)
            if story.item.text != nil {
                Text(story.displayText(translated: settings.titleLanguage == 0))
                    .font(.subheadline)
                    .layoutPriority(1)
                    .textSelection(.enabled)
                    .padding(.top, 4.0)
            }
        }
        .padding(.vertical, 4.0)
    }

    var actions: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .center, spacing: 8) {
                if let url = story.articleURL(translated: settings.opensTranslatedArticles) {
                    Button {
                        presentedURL = PresentedURL(url: url)
                    } label: {
                        Label("Story.OpenArticle", systemImage: "safari")
                    }
                    .buttonStyle(.borderedProminent)
                    if let originalURL = story.articleURL(translated: false) {
                        ShareLink(item: originalURL) {
                            Label("Story.ShareArticle", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(.bordered)
                    }
                }
                ShareLink(item: story.hackerNewsURL) {
                    Label("Story.ShareThread", systemImage: "bubble.left.and.text.bubble.right")
                }
                .buttonStyle(.bordered)
            }
            .buttonBorderShape(.capsule)
            .padding(.horizontal, 16.0)
        }
        .padding(.vertical, 8.0)
    }

    @ViewBuilder
    var commentList: some View {
        ForEach(visibleComments, id: \.comment.id) { entry in
            let flatComment = entry.comment
            let hasChildren = flatComment.comment.item.kids?.isEmpty == false
            CommentItemRow(
                comment: flatComment.comment,
                depth: flatComment.depth,
                isCollapsed: collapsedCommentIDs.contains(flatComment.id),
                hasChildren: hasChildren,
                hiddenReplyCount: entry.hiddenReplyCount,
                isOP: flatComment.comment.item.by != nil && flatComment.comment.item.by == story.item.by,
                showsTranslation: showsTranslation(for: flatComment.id),
                onToggleCollapse: hasChildren ? { toggleCollapse(flatComment.id) } : nil,
                onToggleTranslation: { toggleTranslation(flatComment.id) }
            )
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
        }
        if rootCommentIDs.isEmpty {
            ContentUnavailableView("Comment.Empty",
                                   systemImage: "bubble.left.and.bubble.right",
                                   description: Text("Comment.Empty.Description"))
            .listRowSeparator(.hidden)
        } else if commentLoadFailed {
            ListFooter(footerMode: .error,
                       footerText: String(localized: "Comment.LoadFailed"),
                       retryAction: {
                commentLoadFailed = false
                Task {
                    await loadNextCommentPage()
                }
            })
            .listRowSeparator(.hidden)
        } else if hasMoreComments || isLoadingComments {
            ListFooter(footerMode: .progress,
                       footerText: String(localized: "Loading.Comments"),
                       footerCurrent: fetchedCommentCount,
                       footerTotal: max(story.commentCount, fetchedCommentCount))
            .listRowSeparator(.hidden)
            .id(loadedRootCount * 2 + (isLoadingComments ? 1 : 0))
            .task {
                await loadNextCommentPage()
            }
        }
    }

    var threadMenu: some View {
        Menu {
            Button {
                withAnimation {
                    collapsedCommentIDs = Set(comments.filter {
                        $0.depth == 0 && $0.comment.item.kids?.isEmpty == false
                    }.map(\.id))
                }
            } label: {
                Label("Comment.CollapseAll", systemImage: "rectangle.compress.vertical")
            }
            .disabled(comments.isEmpty)
            Button {
                withAnimation {
                    collapsedCommentIDs.removeAll()
                }
            } label: {
                Label("Comment.ExpandAll", systemImage: "rectangle.expand.vertical")
            }
            .disabled(collapsedCommentIDs.isEmpty)
            Divider()
            Button {
                UIPasteboard.general.url = story.hackerNewsURL
            } label: {
                Label("Shared.CopyLink", systemImage: "link")
            }
        } label: {
            Label("Story.Menu", systemImage: "ellipsis")
        }
    }

    @ViewBuilder
    var translateBanner: some View {
        if settings.showsTranslateBanner {
            Image("TranslateBanner")
        }
    }

    func showsTranslation(for id: Int) -> Bool {
        (settings.commentLanguage == 0) != toggledTranslationIDs.contains(id)
    }

    func toggleCollapse(_ id: Int) {
        withAnimation(.snappy) {
            if collapsedCommentIDs.contains(id) {
                collapsedCommentIDs.remove(id)
            } else {
                collapsedCommentIDs.insert(id)
            }
        }
    }

    func toggleTranslation(_ id: Int) {
        if toggledTranslationIDs.contains(id) {
            toggledTranslationIDs.remove(id)
        } else {
            toggledTranslationIDs.insert(id)
        }
    }

    func loadNextCommentPage() async {
        guard !isLoadingComments, hasMoreComments else { return }
        isLoadingComments = true
        let generation = loadGeneration
        let start = loadedRootCount
        let end = min(rootCommentIDs.count, start + commentPageSize)
        let pageIDs = Array(rootCommentIDs[start..<end])
        var receivedCommentCount = 0
        await stories.fetchCommentThreads(
            rootIDs: pageIDs,
            translator: translator,
            translationService: settings.translationService,
            commentFetchedAction: {
                Task { @MainActor in
                    if generation == loadGeneration {
                        fetchedCommentCount += 1
                    }
                }
            },
            threadFetchedAction: { thread in
                guard generation == loadGeneration else { return }
                receivedCommentCount += thread.count
                let existingIDs = Set(comments.map(\.id))
                comments.append(contentsOf: thread.filter { !existingIDs.contains($0.id) })
            })
        guard generation == loadGeneration else { return }
        if receivedCommentCount == 0 && comments.isEmpty && story.commentCount > 0 {
            commentLoadFailed = true
        } else {
            loadedRootCount = end
        }
        isLoadingComments = false
    }

    func refresh() async {
        if let freshStory = try? await stories.story(id: story.id,
                                                     translator: translator,
                                                     translationService: settings.translationService) {
            story = freshStory
        }
        loadGeneration += 1
        comments.removeAll()
        collapsedCommentIDs.removeAll()
        loadedRootCount = 0
        fetchedCommentCount = 0
        commentLoadFailed = false
        isLoadingComments = false
        await loadNextCommentPage()
    }
}
