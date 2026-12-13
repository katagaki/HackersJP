//
//  CommentThreadView.swift
//  Hackers
//

import SwiftUI

struct CommentNode: Identifiable {
    var comment: FlatComment
    var children: [CommentNode] = []
    var id: Int { comment.id }

    var descendantCount: Int {
        children.reduce(children.count) { $0 + $1.descendantCount }
    }

    static func tree(from comments: [FlatComment]) -> [CommentNode] {
        var roots: [CommentNode] = []
        var stack: [CommentNode] = []
        func pop() {
            let node = stack.removeLast()
            if stack.isEmpty {
                roots.append(node)
            } else {
                stack[stack.count - 1].children.append(node)
            }
        }
        for comment in comments {
            while let last = stack.last?.comment.depth, last >= comment.depth {
                pop()
            }
            stack.append(CommentNode(comment: comment))
        }
        while !stack.isEmpty {
            pop()
        }
        return roots
    }
}

struct CommentThreadView: View {

    var node: CommentNode
    var collapsedIDs: Set<Int>
    var opUsername: String?
    var showsTranslation: (Int) -> Bool
    var onToggleCollapse: (Int) -> Void
    var onToggleTranslation: (Int) -> Void

    var body: some View {
        let isCollapsed = collapsedIDs.contains(node.id)
        let hasChildren = !node.children.isEmpty
        VStack(alignment: .leading, spacing: 0.0) {
            CommentItemRow(
                comment: node.comment.comment,
                depth: node.comment.depth,
                isCollapsed: isCollapsed,
                hasChildren: hasChildren,
                hiddenReplyCount: isCollapsed ? node.descendantCount : 0,
                isOP: opUsername != nil && node.comment.comment.item.by == opUsername,
                showsTranslation: showsTranslation(node.id),
                onToggleCollapse: hasChildren ? { onToggleCollapse(node.id) } : nil,
                onToggleTranslation: { onToggleTranslation(node.id) }
            )
            if hasChildren && !isCollapsed {
                VStack(alignment: .leading, spacing: 0.0) {
                    ForEach(node.children) { child in
                        CommentThreadView(node: child,
                                          collapsedIDs: collapsedIDs,
                                          opUsername: opUsername,
                                          showsTranslation: showsTranslation,
                                          onToggleCollapse: onToggleCollapse,
                                          onToggleTranslation: onToggleTranslation)
                    }
                }
                .transition(.opacity)
            }
        }
        .clipped()
    }
}
