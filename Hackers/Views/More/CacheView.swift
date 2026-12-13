//
//  CacheView.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/25.
//

import SwiftUI

struct CacheView: View {

    @EnvironmentObject var stories: StoryManager
    @EnvironmentObject var settings: SettingsManager

    @State var cachedItems: [HNItemLocalizable] = []
    @State var isConfirmingClear: Bool = false

    var body: some View {
        List {
            Section {
                LabeledContent("Cache.Used", value: usedSpace)
                Button(role: .destructive) {
                    isConfirmingClear = true
                } label: {
                    Text("Cache.Clear")
                }
                .disabled(cachedItems.isEmpty)
            } header: {
                ListSectionHeader(text: "Cache.Storage")
                    .font(.body)
            }
            Section {
                ForEach(cachedItems) { cachedItem in
                    VStack(alignment: .leading, spacing: 2.0) {
                        Text(summary(of: cachedItem))
                            .font(.subheadline)
                            .lineLimit(2)
                        if let cacheDate = cachedItem.cacheDate {
                            Text(cacheDate, format: .relative(presentation: .named))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                ListSectionHeader(text: "Cache.Contents")
                    .font(.body)
            }
        }
        .navigationTitle("More.General.Cache")
        .task {
            reload()
        }
        .confirmationDialog("Cache.Clear.Confirm", isPresented: $isConfirmingClear, titleVisibility: .visible) {
            Button("Cache.Clear", role: .destructive) {
                stories.clearCache()
                reload()
            }
        }
    }

    var usedSpace: String {
        ByteCountFormatter.string(fromByteCount: stories.cacheSize, countStyle: .file)
    }

    func summary(of item: HNItemLocalizable) -> String {
        if item.item.title != nil {
            return item.displayTitle(translated: settings.titleLanguage == 0)
        }
        let text = settings.commentLanguage == 0 && !item.textLocalized.isEmpty ?
            item.textLocalized : (item.textDeformatted() ?? "")
        return text.isEmpty ? String(item.item.id) : text
    }

    func reload() {
        cachedItems = stories.cachedItems.sorted {
            ($0.cacheDate ?? .distantPast) > ($1.cacheDate ?? .distantPast)
        }
    }
}
