//
//  StoryManager+Comments.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/28.
//

import Foundation
import MLKitTranslate

extension StoryManager {

    // MARK: - Comments

    func comment(id: Int,
                 translator: Translator,
                 translationService: Int = 0,
                 fetchFreshComment: Bool = false) async throws -> HNItemLocalizable {
        let cachedComment = cachedItem(id: id)
        let commentItem: HNItem
        do {
            commentItem = try await fetchItem(id: id)
        } catch {
            if let cachedComment {
                return cachedComment
            }
            throw error
        }

        if !fetchFreshComment, var cachedComment, cachedComment.item.text == commentItem.text {
            if cachedComment.item.kids != commentItem.kids || cachedComment.item.isRemoved != commentItem.isRemoved {
                cachedComment.item = commentItem
                cache(newItem: cachedComment)
            }
            return cachedComment
        }

        var newLocalizableItem = HNItemLocalizable(item: commentItem)
        let textToTranslate = newLocalizableItem.textDeformatted() ?? commentItem.text ?? ""
        if !commentItem.isRemoved, !textToTranslate.isEmpty {
            newLocalizableItem.textLocalized = try await translateText(
                textToTranslate,
                translator: translator,
                translationService: translationService)
        }
        newLocalizableItem.cacheDate = Date()
        cache(newItem: newLocalizableItem)
        return newLocalizableItem
    }

    // MARK: - Nested Comment Tree Fetching

    /// Fetches each root comment's whole subtree, delivering threads in their original order as soon as each is ready.
    func fetchCommentThreads(rootIDs: [Int],
                             translator: Translator,
                             translationService: Int = 0,
                             fetchFreshComment: Bool = false,
                             commentFetchedAction: @escaping @Sendable () -> Void,
                             threadFetchedAction: @escaping @MainActor ([FlatComment]) -> Void) async {
        await withTaskGroup(of: (Int, [FlatComment]).self) { group in
            for (index, rootID) in rootIDs.enumerated() {
                group.addTask(priority: .high) {
                    let thread = await self.fetchCommentTree(ids: [rootID],
                                                             translator: translator,
                                                             translationService: translationService,
                                                             fetchFreshComment: fetchFreshComment,
                                                             commentFetchedAction: commentFetchedAction)
                    return (index, thread)
                }
            }
            var pendingThreads: [Int: [FlatComment]] = [:]
            var nextIndex = 0
            for await (index, thread) in group {
                pendingThreads[index] = thread
                while let readyThread = pendingThreads.removeValue(forKey: nextIndex) {
                    await threadFetchedAction(readyThread)
                    nextIndex += 1
                }
            }
        }
        saveCache()
    }

    func fetchCommentTree(ids: [Int],
                          depth: Int = 0,
                          translator: Translator,
                          translationService: Int = 0,
                          fetchFreshComment: Bool = false,
                          commentFetchedAction: @escaping @Sendable () -> Void) async -> [FlatComment] {
        let fetchedComments = await withTaskGroup(of: (Int, HNItemLocalizable?).self,
                                      returning: [Int: HNItemLocalizable].self) { group in
            var results = [Int: HNItemLocalizable]()
            for id in ids {
                group.addTask(priority: .high) {
                    do {
                        let comment = try await self.comment(id: id,
                                                             translator: translator,
                                                             translationService: translationService,
                                                             fetchFreshComment: fetchFreshComment)
                        commentFetchedAction()
                        return (id, comment)
                    } catch {
                        #if DEBUG
                        debugPrint(error.localizedDescription)
                        #endif
                        return (id, nil)
                    }
                }
            }
            for await result in group {
                if let comment = result.1 {
                    results[result.0] = comment
                }
            }
            return results
        }

        let childTrees = await withTaskGroup(of: (Int, [FlatComment]).self,
                                              returning: [Int: [FlatComment]].self) { group in
            var trees = [Int: [FlatComment]]()
            for id in ids {
                guard let kids = fetchedComments[id]?.item.kids, !kids.isEmpty else { continue }
                group.addTask(priority: .high) {
                    let children = await self.fetchCommentTree(ids: kids,
                                                                depth: depth + 1,
                                                                translator: translator,
                                                                translationService: translationService,
                                                                fetchFreshComment: fetchFreshComment,
                                                                commentFetchedAction: commentFetchedAction)
                    return (id, children)
                }
            }
            for await (id, children) in group {
                trees[id] = children
            }
            return trees
        }

        var result = [FlatComment]()
        for id in ids {
            guard let comment = fetchedComments[id] else { continue }
            let children = childTrees[id] ?? []
            // Removed comments are only kept as placeholders so their replies stay in context
            if comment.item.isRemoved && children.isEmpty {
                continue
            }
            result.append(FlatComment(comment: comment, depth: depth))
            result.append(contentsOf: children)
        }
        return result
    }
}
