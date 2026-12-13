//
//  MoreView.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/23.
//

import SwiftUI

struct MoreView: View {

    @EnvironmentObject var navigationManager: NavigationManager
    @EnvironmentObject var settings: SettingsManager

    var body: some View {
        NavigationStack(path: $navigationManager.moreTabPath) {
            List {
                generalSection
                feedSection
                languageSection
                aboutSection
            }
            .navigationDestination(for: ViewPath.self, destination: { viewPath in
                switch viewPath {
                case .moreCache: CacheView()
                case .moreAttributions: MoreLicensesView()
                default: Color.clear
                }
            })
            .navigationTitle("ViewTitle.More")
        }
    }

    @ViewBuilder
    private var generalSection: some View {
        Section {
            Picker("More.General.StartupTab", selection: $settings.startupTab) {
                Text("Tab.Feed").tag(TabType.feed.rawValue)
                Text("Tab.Jobs").tag(TabType.jobs.rawValue)
                Text("Tab.Show").tag(TabType.show.rawValue)
            }
            NavigationLink("More.General.Cache", value: ViewPath.moreCache)
        } header: {
            Text("More.General")
        }
    }

    @ViewBuilder
    private var feedSection: some View {
        Section {
            Picker("More.Feed.Sort", selection: $settings.feedSort) {
                ForEach(HNStoryType.feedSorts, id: \.self) { sort in
                    Text(sort.sortTitle).tag(sort)
                }
            }
            Picker("More.Feed.PageSize", selection: $settings.pageStoryCount) {
                ForEach([10, 20, 30], id: \.self) { count in
                    Text("More.Feed.PageSize.Count \(count)").tag(count)
                }
            }
        } header: {
            Text("Tab.Feed")
        }
    }

    @ViewBuilder
    private var languageSection: some View {
        Section {
            Picker("More.Language.Service", selection: $settings.translationService) {
                Text("More.Language.Service.Google").tag(0)
                Text("More.Language.Service.Apple").tag(1)
            }
            Picker("More.Language.Titles", selection: $settings.titleLanguage) {
                Text("Shared.Japanese").tag(0)
                Text("Shared.English").tag(1)
            }
            Picker("More.Language.Comments", selection: $settings.commentLanguage) {
                Text("Shared.Japanese").tag(0)
                Text("Shared.English").tag(1)
            }
            Picker("More.Language.Articles", selection: $settings.linkLanguage) {
                Text("Shared.Japanese").tag(0)
                Text("Shared.English").tag(1)
            }
        } header: {
            Text("More.Language")
        } footer: {
            Text("More.Language.Footer")
        }
    }

    @ViewBuilder
    private var aboutSection: some View {
        Section {
            Link(destination: URL(string: "https://github.com/katagaki/HackersJP")!) {
                HStack {
                    Text("More.GitHub")
                    Spacer()
                    Text(verbatim: "katagaki/HackersJP")
                        .foregroundStyle(.secondary)
                }
            }
            .tint(.primary)
            NavigationLink("More.Attributions", value: ViewPath.moreAttributions)
        } footer: {
            Text(verbatim: "\(settings.versionNumber) (\(settings.buildNumber))")
        }
    }
}
