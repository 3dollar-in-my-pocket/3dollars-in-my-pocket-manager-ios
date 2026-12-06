import XCTest

@testable import _dollar_in_my_pocket_manager

final class StorePostApiTests: XCTestCase {
    func test_TH1678_TC31_소식좋아요API는_stickers경로와PUT으로LIKE를보낸다() {
        let api = StorePostApi.replaceNewsPostStickers(
            storeId: "store-1",
            postId: "post-1",
            input: StickersReplaceRequest(stickers: [.init(stickerId: "LIKE")])
        )

        let stickers = api.parameters?["stickers"] as? [[String: Any]]

        XCTAssertEqual(api.path, "/v1/store/store-1/news-post/post-1/stickers")
        XCTAssertEqual(api.method, .put)
        XCTAssertEqual(stickers?.compactMap { $0["stickerId"] as? String }, ["LIKE"])
    }

    func test_TH1678_TC31_소식좋아요취소는_빈stickers를보낸다() {
        let api = StorePostApi.replaceNewsPostStickers(
            storeId: "store-1",
            postId: "post-1",
            input: StickersReplaceRequest(stickers: [])
        )

        let stickers = api.parameters?["stickers"] as? [Any]

        XCTAssertEqual(stickers?.count, 0)
    }
}
