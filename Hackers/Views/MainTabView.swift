//
//  MainTabView.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/22.
//

import SwiftUI

struct MainTabView: View {

    @EnvironmentObject var tabManager: TabManager
    @EnvironmentObject var navigationManager: NavigationManager
    @EnvironmentObject var stories: StoryManager
    @EnvironmentObject var settings: SettingsManager

    var body: some View {
        TabView(selection: $tabManager.selectedTab) {
            Tab("Tab.Feed", systemImage: "newspaper.fill", value: TabType.feed) {
                StoriesView(type: settings.feedSort)
            }
            Tab("Tab.Jobs", systemImage: "briefcase.fill", value: TabType.jobs) {
                StoriesView(type: .job)
            }
            Tab("Tab.Show", systemImage: "sparkles.rectangle.stack.fill", value: TabType.show) {
                StoriesView(type: .show)
            }
            Tab("ViewTitle.More", systemImage: "ellipsis", value: TabType.more) {
                MoreView()
            }
        }
        .task {
            tabManager.selectedTab = TabType(rawValue: settings.startupTab) ?? .feed
            stories.cleanUpCache()
        }
        .onReceive(tabManager.$selectedTab, perform: { newValue in
            if newValue == tabManager.previouslySelectedTab {
                navigationManager.popToRoot(for: newValue)
            }
            tabManager.previouslySelectedTab = newValue
        })
    }
}
