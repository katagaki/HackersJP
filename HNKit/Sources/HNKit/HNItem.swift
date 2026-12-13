import Foundation

public struct HNItem: Codable, Hashable, Sendable {
    public var id: Int
    public var deleted: Bool?
    public var type: String
    public var by: String?
    public var time: Int64
    public var text: String?
    public var dead: Bool?
    public var parent: Int?
    public var poll: Int?
    public var kids: [Int]?
    public var url: String?
    public var score: Int?
    public var title: String?
    public var parts: [Int]?
    public var descendants: Int?

    public var isRemoved: Bool {
        deleted == true || dead == true
    }
}
