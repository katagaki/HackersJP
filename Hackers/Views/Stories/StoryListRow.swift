//
//  StoryListRow.swift
//  Hackers
//

import SwiftUI

struct StoryListRow: View {

    var story: HNItemLocalizable
    var opensArticleDirectly: Bool = false
    var open: (HNItemLocalizable) -> Void

    var body: some View {
        Group {
            if opensArticleDirectly, story.item.url != nil {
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
        .listRowInsets(.vertical, 6.0)
        .contextMenu {
            contextMenu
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

    @ViewBuilder
    var contextMenu: some View {
        if story.item.url != nil {
            Button {
                open(story)
            } label: {
                Label("Story.OpenArticle", systemImage: "safari")
            }
            if let url = story.articleURL {
                ShareLink(item: url) {
                    Label("Story.ShareArticle", systemImage: "square.and.arrow.up")
                }
            }
        }
        ShareLink(item: story.hackerNewsURL) {
            Label("Story.ShareThread", systemImage: "bubble.left.and.text.bubble.right")
        }
        Button {
            UIPasteboard.general.url = story.articleURL ?? story.hackerNewsURL
        } label: {
            Label("Shared.CopyLink", systemImage: "link")
        }
    }
}
