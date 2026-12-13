//
//  HNItemLocalizable.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/25.
//

import Foundation
import SwiftSoup
import UIKit

struct HNItemLocalizable: Identifiable, Equatable, Hashable, Codable {

    var id: Int { item.id }

    var item: HNItem

    var titleLocalized: String = ""
    var textLocalized: String = ""
    var isShowHNStory: Bool = false
    var faviconURL: String?
    var cacheDate: Date?

    static func == (lhs: HNItemLocalizable, rhs: HNItemLocalizable) -> Bool {
        lhs.id == rhs.id &&
        lhs.faviconURL == rhs.faviconURL &&
        lhs.titleLocalized == rhs.titleLocalized &&
        lhs.textLocalized == rhs.textLocalized &&
        lhs.item.score == rhs.item.score &&
        lhs.item.descendants == rhs.item.descendants &&
        lhs.item.kids == rhs.item.kids &&
        lhs.item.text == rhs.item.text
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    func articleURL(translated: Bool) -> URL? {
        guard let itemURL = item.url, let url = URL(string: itemURL) else { return nil }
        guard translated,
              let host = url.host(),
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url
        }
        components.scheme = "https"
        components.host = "\(host.replacingOccurrences(of: "-", with: "--").replacingOccurrences(of: ".", with: "-")).translate.goog"
        components.port = nil
        if components.path.isEmpty {
            components.path = "/"
        }
        components.queryItems = (components.queryItems ?? []) + [
            URLQueryItem(name: "_x_tr_sl", value: "auto"),
            URLQueryItem(name: "_x_tr_tl", value: "ja"),
            URLQueryItem(name: "_x_tr_hl", value: "ja")
        ]
        return components.url ?? url
    }

    var date: Date {
        Date(timeIntervalSince1970: TimeInterval(item.time))
    }

    var commentCount: Int {
        item.descendants ?? item.kids?.count ?? 0
    }

    func displayTitle(translated: Bool) -> String {
        if translated, !titleLocalized.isEmpty {
            return titleLocalized
        }
        return item.title ?? ""
    }

    func displayText(translated: Bool) -> AttributedString {
        if translated, !textLocalized.isEmpty {
            return HNText.linkified(textLocalized, originalHTML: item.text)
        }
        return HNText.attributed(fromHTML: item.text ?? "")
    }

    var hackerNewsURL: URL {
        URL(string: "https://news.ycombinator.com/item?id=\(item.id)")!
    }

    func hostname() -> String? {
        if let url = item.url {
            return URL(string: url)?.host
        } else {
            return nil
        }
    }

    func textDeformatted() -> String? {
        do {
            if let text = item.text {
                let doc = try SwiftSoup.parse(text.replacingOccurrences(of: "<p>", with: "\\n")
                    .replacingOccurrences(of: "<br>", with: "\\n")
                    .replacingOccurrences(of: "</br>", with: "\\n"))
                return try doc.text().replacingOccurrences(of: "\\n", with: "\n")
            }
        } catch {
            #if DEBUG
            debugPrint(error.localizedDescription)
            #endif
        }
        return nil
    }
}
