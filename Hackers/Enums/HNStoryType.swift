//
//  HNStoryType.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/23.
//

import Foundation

enum HNStoryType: Int, Codable, CaseIterable {
    case top = 0
    case new = 1
    case best = 2
    case show = 3
    case job = 4

    static let feedSorts: [HNStoryType] = [.top, .new, .best]

    var isFeed: Bool {
        HNStoryType.feedSorts.contains(self)
    }

    var jsonName: String {
        switch self {
        case .top: "topstories"
        case .new: "newstories"
        case .best: "beststories"
        case .show: "showstories"
        case .job: "jobstories"
        }
    }

    var viewTitle: String {
        switch self {
        case .top, .new, .best: String(localized: "Tab.Feed")
        case .show: String(localized: "Tab.Show")
        case .job: String(localized: "Tab.Jobs")
        }
    }

    var sortTitle: String {
        switch self {
        case .top: String(localized: "Feed.Sort.Top")
        case .new: String(localized: "Feed.Sort.New")
        case .best: String(localized: "Feed.Sort.Best")
        case .show: String(localized: "Tab.Show")
        case .job: String(localized: "Tab.Jobs")
        }
    }

    var sortSymbol: String {
        switch self {
        case .top: "flame"
        case .new: "clock"
        case .best: "star"
        case .show: "sparkles"
        case .job: "briefcase"
        }
    }
}
