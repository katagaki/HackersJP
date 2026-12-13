//
//  NavigationManager.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/30.
//

import Foundation

class NavigationManager: ObservableObject {

    @Published var feedTabPath: [HNItemLocalizable] = []
    @Published var jobsTabPath: [HNItemLocalizable] = []
    @Published var showTabPath: [HNItemLocalizable] = []
    @Published var moreTabPath: [ViewPath] = []
    @Published var searchTabPath: [HNItemLocalizable] = []

    func popToRoot(for tab: TabType) {
        switch tab {
        case .feed:
            feedTabPath.removeAll()
        case .jobs:
            jobsTabPath.removeAll()
        case .show:
            showTabPath.removeAll()
        case .more:
            moreTabPath.removeAll()
        case .search:
            searchTabPath.removeAll()
        }
    }

    func push(_ viewPath: AnyObject, for tab: TabType) {
        switch tab {
        case .feed:
            feedTabPath.append(viewPath as! HNItemLocalizable)
        case .jobs:
            jobsTabPath.append(viewPath as! HNItemLocalizable)
        case .show:
            showTabPath.append(viewPath as! HNItemLocalizable)
        case .more:
            moreTabPath.append(viewPath as! ViewPath)
        case .search:
            searchTabPath.append(viewPath as! HNItemLocalizable)
        }
    }

    func pop(for tab: TabType) {
        switch tab {
        case .feed:
            if !feedTabPath.isEmpty {
                feedTabPath.removeLast()
            }
        case .jobs:
            if !jobsTabPath.isEmpty {
                jobsTabPath.removeLast()
            }
        case .show:
            if !showTabPath.isEmpty {
                showTabPath.removeLast()
            }
        case .more:
            if !moreTabPath.isEmpty {
                moreTabPath.removeLast()
            }
        case .search:
            if !searchTabPath.isEmpty {
                searchTabPath.removeLast()
            }
        }
    }
}
