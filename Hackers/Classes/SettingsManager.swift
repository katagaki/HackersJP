//
//  SettingsManager.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/25.
//

import Foundation

class SettingsManager: ObservableObject {

    let defaults = UserDefaults.standard
    let versionNumber: String = Bundle.main.infoDictionary!["CFBundleShortVersionString"] as? String ?? "Dev"
    let buildNumber: String = Bundle.main.infoDictionary!["CFBundleVersion"] as? String ?? "Dev"

    @Published var startupTab: Int {
        didSet { defaults.set(startupTab, forKey: "StartupTab") }
    }
    @Published var feedSort: HNStoryType {
        didSet { defaults.set(feedSort.rawValue, forKey: "FeedSort") }
    }
    @Published var pageStoryCount: Int {
        didSet { defaults.set(pageStoryCount, forKey: "PageStoryCount") }
    }
    @Published var titleLanguage: Int {
        didSet { defaults.set(titleLanguage, forKey: "TitleLanguage") }
    }
    @Published var linkLanguage: Int {
        didSet { defaults.set(linkLanguage, forKey: "LinkLanguage") }
    }
    @Published var commentLanguage: Int {
        didSet { defaults.set(commentLanguage, forKey: "CommentLanguage") }
    }
    @Published var translationService: Int {
        didSet { defaults.set(translationService, forKey: "TranslationService") }
    }

    var opensTranslatedArticles: Bool {
        linkLanguage == 0 && translationService == 0
    }

    var showsTranslateBanner: Bool {
        translationService == 0 && (titleLanguage == 0 || commentLanguage == 0)
    }

    init() {
        defaults.register(defaults: [
            "StartupTab": 0,
            "FeedSort": HNStoryType.top.rawValue,
            "PageStoryCount": 20,
            "TitleLanguage": 0,
            "LinkLanguage": 0,
            "CommentLanguage": 0,
            "TranslationService": 0
        ])
        defaults.setValue("\(versionNumber).\(buildNumber)", forKey: "CurrentVersion")

        startupTab = defaults.integer(forKey: "StartupTab")
        feedSort = HNStoryType(rawValue: defaults.integer(forKey: "FeedSort")) ?? .top
        pageStoryCount = defaults.integer(forKey: "PageStoryCount")
        titleLanguage = defaults.integer(forKey: "TitleLanguage")
        linkLanguage = defaults.integer(forKey: "LinkLanguage")
        commentLanguage = defaults.integer(forKey: "CommentLanguage")
        translationService = defaults.integer(forKey: "TranslationService")
    }
}
