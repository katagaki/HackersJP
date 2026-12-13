//
//  HNText.swift
//  Hackers
//
//  Created by シンジャスティン on 2026/12/13.
//

import Foundation
import SwiftSoup

enum HNText {

    static func attributed(fromHTML html: String) -> AttributedString {
        guard let body = try? SwiftSoup.parseBodyFragment(html).body() else {
            return AttributedString(html)
        }
        var result = AttributedString()
        append(childrenOf: body, to: &result, intent: [], link: nil)
        return trimmed(result)
    }

    static func linkified(_ text: String, originalHTML: String? = nil) -> AttributedString {
        let originalLinks = originalHTML.map(links(in:)) ?? []
        var result = AttributedString(text)
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return result
        }
        let nsText = text as NSString
        for match in detector.matches(in: text, range: NSRange(location: 0, length: nsText.length)) {
            guard let url = match.url,
                  let range = Range(match.range, in: text),
                  let attributedRange = Range(range, in: result) else { continue }
            let matchedText = String(text[range])
            let fullURL = originalLinks.first { href in
                href.hasPrefix(matchedText) || matchedText.hasPrefix(href)
            }.flatMap(URL.init(string:))
            result[attributedRange].link = fullURL ?? url
        }
        return result
    }

    private static func links(in html: String) -> [String] {
        guard let anchors = try? SwiftSoup.parseBodyFragment(html).select("a[href]") else { return [] }
        return anchors.array().compactMap { try? $0.attr("href") }
    }

    private static func append(childrenOf node: Node,
                               to result: inout AttributedString,
                               intent: InlinePresentationIntent,
                               link: URL?) {
        for child in node.getChildNodes() {
            if let textNode = child as? TextNode {
                let isCode = intent.contains(.code)
                let text = isCode ? textNode.getWholeText() : textNode.text()
                guard !text.isEmpty else { continue }
                var run = AttributedString(text)
                if !intent.isEmpty {
                    run.inlinePresentationIntent = intent
                }
                if let link {
                    run.link = link
                }
                result += run
            } else if let element = child as? Element {
                switch element.tagName() {
                case "p":
                    startNewParagraph(in: &result)
                    append(childrenOf: element, to: &result, intent: intent, link: link)
                case "br":
                    result += AttributedString("\n")
                case "a":
                    let href = (try? element.attr("href")) ?? ""
                    append(childrenOf: element, to: &result, intent: intent, link: URL(string: href) ?? link)
                case "i", "em":
                    append(childrenOf: element, to: &result, intent: intent.union(.emphasized), link: link)
                case "b", "strong":
                    append(childrenOf: element, to: &result, intent: intent.union(.stronglyEmphasized), link: link)
                case "pre":
                    startNewParagraph(in: &result)
                    append(childrenOf: element, to: &result, intent: intent.union(.code), link: link)
                case "code":
                    append(childrenOf: element, to: &result, intent: intent.union(.code), link: link)
                default:
                    append(childrenOf: element, to: &result, intent: intent, link: link)
                }
            }
        }
    }

    private static func startNewParagraph(in result: inout AttributedString) {
        guard !result.characters.isEmpty else { return }
        while result.characters.last == "\n" || result.characters.last == " " {
            result.characters.removeLast()
        }
        result += AttributedString("\n\n")
    }

    private static func trimmed(_ text: AttributedString) -> AttributedString {
        var result = text
        while let last = result.characters.last, last.isWhitespace {
            result.characters.removeLast()
        }
        while let first = result.characters.first, first.isWhitespace {
            result.characters.removeFirst()
        }
        return result
    }
}
