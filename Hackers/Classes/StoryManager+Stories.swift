//
//  StoryManager+Stories.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/28.
//

import Alamofire
import FaviconFinder
import Foundation
import MLKitTranslate

extension StoryManager {

    // MARK: - Items

    func fetchItem(id: Int) async throws -> HNItem {
        try await AF.request("\(apiEndpoint)/item/\(id).json", method: .get)
            .serializingDecodable(HNItem.self, decoder: JSONDecoder()).value
    }

    // MARK: - Stories

    func fetchStories(ids: [Int],
                      translator: Translator,
                      translationService: Int = 0,
                      fetchFreshStory: Bool = false,
                      storyFetchedAction: @escaping () -> Void) async -> [HNItemLocalizable] {
        let fetchedStories = await withTaskGroup(of: HNItemLocalizable?.self,
                                      returning: [Int: HNItemLocalizable].self, body: { group in
            var stories: [Int: HNItemLocalizable] = [:]
            for id in ids {
                group.addTask(priority: .high) {
                    do {
                        return try await self.story(id: id,
                                                    translator: translator,
                                                    translationService: translationService,
                                                    fetchFreshStory: fetchFreshStory)
                    } catch {
                        #if DEBUG
                        debugPrint(error.localizedDescription)
                        #endif
                        return nil
                    }
                }
            }
            for await result in group {
                if let result = result {
                    storyFetchedAction()
                    stories[result.id] = result
                }
            }
            return stories
        })
        saveCache()
        return ids.compactMap { fetchedStories[$0] }
    }

    func story(id: Int,
               translator: Translator,
               translationService: Int = 0,
               fetchFreshStory: Bool = false) async throws -> HNItemLocalizable {
        let cachedStory = cachedItem(id: id)
        var storyItem: HNItem
        do {
            storyItem = try await fetchItem(id: id)
        } catch {
            if let cachedStory {
                return cachedStory
            }
            throw error
        }

        let isShowHN = storyItem.title?.starts(with: "Show HN: ") == true
        if isShowHN {
            storyItem.title = storyItem.title?.replacingOccurrences(of: "Show HN: ", with: "")
        }

        // Metadata such as score and replies changes often, but translations can be reused
        if !fetchFreshStory, var cachedStory,
           cachedStory.item.title == storyItem.title,
           cachedStory.item.text == storyItem.text {
            cachedStory.item = storyItem
            cachedStory.isShowHNStory = isShowHN
            cache(newItem: cachedStory)
            return cachedStory
        }

        var newLocalizableItem = HNItemLocalizable(item: storyItem)
        newLocalizableItem.isShowHNStory = isShowHN
        let textToTranslate = newLocalizableItem.textDeformatted() ?? storyItem.text ?? ""

        async let titleTranslation: String? = {
            guard let title = storyItem.title, !title.isEmpty else { return nil }
            return try await self.translateText(title, translator: translator, translationService: translationService)
        }()

        async let textTranslation: String = {
            guard !textToTranslate.isEmpty else { return "" }
            return try await self.translateText(textToTranslate,
                                                translator: translator,
                                                translationService: translationService)
        }()

        async let faviconURL: String? = {
            if let cachedFavicon = cachedStory?.faviconURL {
                return cachedFavicon
            }
            guard let url = storyItem.url, let parsedURL = URL(string: url) else { return nil }
            do {
                let fetchedFavicon = try await FaviconFinder(
                    url: parsedURL,
                    preferredType: .html,
                    preferences: [
                        .html: FaviconType.appleTouchIconPrecomposed.rawValue,
                        .ico: "favicon.ico",
                        .webApplicationManifestFile: FaviconType.launcherIcon4x.rawValue
                    ],
                    downloadImage: false,
                    logEnabled: false
                ).downloadFavicon()
                return fetchedFavicon.url.absoluteString
            } catch {
                return nil
            }
        }()

        newLocalizableItem.titleLocalized = try await titleTranslation ?? ""
        newLocalizableItem.textLocalized = try await textTranslation
        newLocalizableItem.faviconURL = await faviconURL
        newLocalizableItem.cacheDate = Date()
        cache(newItem: newLocalizableItem)
        return newLocalizableItem
    }
}
