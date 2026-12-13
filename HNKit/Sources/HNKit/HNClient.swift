import Foundation

public enum HNError: Error, Sendable {
    case badStatus(Int)
}

public struct HNClient: Sendable {

    public static let shared = HNClient()

    public let baseURL: URL
    public let searchURL: URL
    private let session: URLSession

    public init(session: URLSession = .shared,
                baseURL: URL = URL(string: "https://hacker-news.firebaseio.com/v0")!,
                searchURL: URL = URL(string: "https://hn.algolia.com/api/v1")!) {
        self.session = session
        self.baseURL = baseURL
        self.searchURL = searchURL
    }

    public func item(id: Int) async throws -> HNItem {
        try await get(baseURL.appending(path: "item/\(id).json"))
    }

    public func storyIDs(_ list: HNStoryList) async throws -> [Int] {
        try await get(baseURL.appending(path: "\(list.rawValue).json"))
    }

    public func search(_ query: String,
                       sort: HNSearchSort = .relevance,
                       page: Int = 0,
                       hitsPerPage: Int = 20) async throws -> HNSearchPage {
        let url = searchURL.appending(path: sort.path).appending(queryItems: [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "tags", value: "story"),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "hitsPerPage", value: String(hitsPerPage))
        ])
        let response: HNSearchResponse = try await get(url)
        return response.searchPage
    }

    // Requests outlive the view task that started them, so list footers don't cancel their own loads
    private func get<T: Decodable & Sendable>(_ url: URL) async throws -> T {
        let session = session
        let (data, response) = try await Task { try await session.data(from: url) }.value
        if let response = response as? HTTPURLResponse, !(200..<300).contains(response.statusCode) {
            throw HNError.badStatus(response.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
