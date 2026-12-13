import Foundation

public enum HNSearchSort: Hashable, Sendable {
    case relevance
    case newest

    var path: String {
        switch self {
        case .relevance: "search"
        case .newest: "search_by_date"
        }
    }
}

public struct HNSearchPage: Sendable {
    public var ids: [Int]
    public var page: Int
    public var pageCount: Int
    public var totalCount: Int

    public var hasMore: Bool {
        page + 1 < pageCount
    }
}

struct HNSearchResponse: Decodable {
    struct Hit: Decodable {
        var objectID: String
    }

    var hits: [Hit]
    var page: Int
    var nbPages: Int
    var nbHits: Int

    var searchPage: HNSearchPage {
        HNSearchPage(ids: hits.compactMap { Int($0.objectID) },
                     page: page,
                     pageCount: nbPages,
                     totalCount: nbHits)
    }
}
