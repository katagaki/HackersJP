import Foundation
import Testing
@testable import HNKit

@Test func decodesItem() throws {
    let json = """
    {"by":"pg","descendants":3,"id":1,"kids":[15,234509],"score":57,"time":1160418111,
     "title":"Y Combinator","type":"story","url":"http://ycombinator.com"}
    """
    let item = try JSONDecoder().decode(HNItem.self, from: Data(json.utf8))
    #expect(item.id == 1)
    #expect(item.kids == [15, 234509])
    #expect(!item.isRemoved)
}

@Test func decodesSearchPage() throws {
    let json = """
    {"hits":[{"objectID":"43700607","title":"A"},{"objectID":"10669891","title":"B"}],
     "page":0,"nbPages":50,"nbHits":30156,"hitsPerPage":20}
    """
    let page = try JSONDecoder().decode(HNSearchResponse.self, from: Data(json.utf8)).searchPage
    #expect(page.ids == [43700607, 10669891])
    #expect(page.totalCount == 30156)
    #expect(page.hasMore)
}

@Test func lastSearchPageHasNoMore() throws {
    let json = #"{"hits":[],"page":2,"nbPages":3,"nbHits":45}"#
    let page = try JSONDecoder().decode(HNSearchResponse.self, from: Data(json.utf8)).searchPage
    #expect(!page.hasMore)
}
