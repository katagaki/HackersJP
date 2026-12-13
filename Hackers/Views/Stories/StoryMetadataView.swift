//
//  StoryMetadataView.swift
//  Hackers
//
//  Created by シンジャスティン on 2026/12/13.
//

import SwiftUI

struct StoryMetadataView: View {

    var story: HNItemLocalizable
    var showsAuthor: Bool = false

    var body: some View {
        HStack(alignment: .center, spacing: 10.0) {
            if story.item.type != "job" {
                if let score = story.item.score {
                    Label {
                        Text(score, format: .number)
                    } icon: {
                        Image(systemName: "arrow.up")
                    }
                    .accessibilityLabel(Text("Story.Points \(score)"))
                }
                Label {
                    Text(story.commentCount, format: .number)
                } icon: {
                    Image(systemName: "bubble.left")
                }
                .accessibilityLabel(Text("Story.CommentCount \(story.commentCount)"))
            }
            if showsAuthor, let author = story.item.by {
                Label(author, systemImage: "person")
            }
            Label {
                Text(story.date, format: .relative(presentation: .named, unitsStyle: .abbreviated))
            } icon: {
                Image(systemName: "clock")
            }
        }
        .labelStyle(CompactLabelStyle())
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
}

struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .center, spacing: 3.0) {
            configuration.icon
                .imageScale(.small)
            configuration.title
        }
    }
}

struct FaviconView: View {

    var faviconURL: String?
    var size: CGFloat = 14.0

    var body: some View {
        Group {
            if let faviconURL, let url = URL(string: faviconURL) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFit()
                } placeholder: {
                    placeholder
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.2))
    }

    var placeholder: some View {
        Image(systemName: "globe")
            .resizable()
            .scaledToFit()
            .foregroundStyle(.secondary)
    }
}
