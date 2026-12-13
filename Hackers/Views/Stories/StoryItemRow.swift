//
//  StoryItemRow.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/23.
//

import SwiftUI

struct StoryItemRow: View {

    @EnvironmentObject var stories: StoryManager
    @EnvironmentObject var settings: SettingsManager

    var story: HNItemLocalizable

    var body: some View {
        VStack(alignment: .leading, spacing: 4.0) {
            if story.hostname() != nil || story.isShowHNStory {
                HStack(alignment: .center, spacing: 4.0) {
                    if let hostname = story.hostname() {
                        FaviconView(faviconURL: story.faviconURL, size: 12.0)
                        Text(hostname)
                            .truncationMode(.middle)
                    }
                    if story.isShowHNStory {
                        Text("Story.ShowHN")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 5.0)
                            .padding(.vertical, 1.0)
                            .background(.accent.opacity(0.15), in: .capsule)
                            .foregroundStyle(.accent)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Text(story.displayTitle(translated: settings.titleLanguage == 0))
                .font(.body.weight(.medium))
                .foregroundStyle(stories.isRead(story.id) ? .secondary : .primary)
                .layoutPriority(1)
            StoryMetadataView(story: story)
        }
        .padding(.vertical, 2.0)
        .accessibilityElement(children: .combine)
    }
}
