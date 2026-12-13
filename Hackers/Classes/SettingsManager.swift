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
    @Published var commentLanguage: Int {
        didSet { defaults.set(commentLanguage, forKey: "CommentLanguage") }
    }

    init() {
        defaults.register(defaults: [
            "StartupTab": 0,
            "FeedSort": HNStoryType.top.rawValue,
            "PageStoryCount": 20,
            "TitleLanguage": 0,
            "CommentLanguage": 0
        ])
        defaults.setValue("\(versionNumber).\(buildNumber)", forKey: "CurrentVersion")

        startupTab = defaults.integer(forKey: "StartupTab")
        feedSort = HNStoryType(rawValue: defaults.integer(forKey: "FeedSort")) ?? .top
        pageStoryCount = defaults.integer(forKey: "PageStoryCount")
        titleLanguage = defaults.integer(forKey: "TitleLanguage")
        commentLanguage = defaults.integer(forKey: "CommentLanguage")
    }
}
