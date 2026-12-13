//
//  CommentItemRow.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/25.
//

import SwiftUI

struct CommentItemRow: View {

    var comment: HNItemLocalizable
    var depth: Int = 0
    var isCollapsed: Bool = false
    var hasChildren: Bool = false
    var hiddenReplyCount: Int = 0
    var isOP: Bool = false
    var showsTranslation: Bool = true
    var onToggleCollapse: (() -> Void)?
    var onToggleTranslation: (() -> Void)?

    private let depthColors: [Color] = [
        .blue, .green, .orange, .purple, .red, .teal, .indigo, .mint
    ]

    var body: some View {
        HStack(spacing: 0) {
            if depth > 0 {
                HStack(spacing: 4) {
                    ForEach(0..<depth, id: \.self) { level in
                        Rectangle()
                            .fill(depthColors[level % depthColors.count].opacity(0.7))
                            .frame(width: 2)
                    }
                }
                .padding(.trailing, 8)
            }
            VStack(alignment: .leading, spacing: 0.0) {
                VStack(alignment: .leading, spacing: 4.0) {
                    header
                    if !isCollapsed {
                        Group {
                            if comment.item.isRemoved {
                                Text("Comment.Removed")
                                    .font(.subheadline)
                                    .italic()
                                    .foregroundStyle(.tertiary)
                            } else {
                                Text(comment.displayText(translated: showsTranslation))
                                    .font(.subheadline)
                                    .layoutPriority(1)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .transition(.opacity)
                    }
                }
                .padding(.vertical, 10.0)
                .padding(.trailing, 16.0)
                Divider()
            }
        }
        .padding(.leading, 16.0)
        .clipped()
        .contentShape(.rect)
        .onTapGesture {
            if hasChildren {
                onToggleCollapse?()
            }
        }
        .contextMenu {
            contextMenu
        }
        .accessibilityAction(named: Text(isCollapsed ? "Comment.Expand" : "Comment.Collapse")) {
            onToggleCollapse?()
        }
    }

    var header: some View {
        HStack(alignment: .center, spacing: 6.0) {
            Text(comment.item.by ?? String(localized: "Comment.UnknownUser"))
                .fontWeight(isOP ? .semibold : .medium)
                .foregroundStyle(isOP ? Color.accentColor : Color.primary)
            if isOP {
                Text("Comment.OP")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 5.0)
                    .padding(.vertical, 1.0)
                    .background(Color.accentColor.opacity(0.15), in: .capsule)
                    .foregroundStyle(Color.accentColor)
                    .accessibilityLabel(Text("Comment.OP.Accessibility"))
            }
            Text(comment.date, format: .relative(presentation: .named, unitsStyle: .abbreviated))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            if isCollapsed && hiddenReplyCount > 0 {
                Text("Comment.HiddenReplies \(hiddenReplyCount)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if hasChildren {
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isCollapsed ? -90 : 0))
            }
        }
        .font(.caption)
        .lineLimit(1)
    }

    @ViewBuilder
    var contextMenu: some View {
        if !comment.item.isRemoved {
            Button {
                UIPasteboard.general.string = String(comment.displayText(translated: showsTranslation).characters)
            } label: {
                Label("Comment.Copy", systemImage: "doc.on.doc")
            }
            if !comment.textLocalized.isEmpty, let onToggleTranslation {
                Button(action: onToggleTranslation) {
                    if showsTranslation {
                        Label("Comment.ShowOriginal", systemImage: "character.bubble")
                    } else {
                        Label("Comment.ShowTranslation", systemImage: "translate")
                    }
                }
            }
        }
        if hasChildren, let onToggleCollapse {
            Button(action: onToggleCollapse) {
                if isCollapsed {
                    Label("Comment.Expand", systemImage: "rectangle.expand.vertical")
                } else {
                    Label("Comment.Collapse", systemImage: "rectangle.compress.vertical")
                }
            }
        }
        ShareLink(item: comment.hackerNewsURL) {
            Label("Comment.Share", systemImage: "square.and.arrow.up")
        }
    }
}
