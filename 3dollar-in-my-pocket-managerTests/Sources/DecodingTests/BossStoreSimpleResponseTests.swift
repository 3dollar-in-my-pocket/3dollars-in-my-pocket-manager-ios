import XCTest

@testable import _dollar_in_my_pocket_manager

final class BossStoreSimpleResponseTests: XCTestCase {
    func test_TH1678_TC10_주변가게응답에서_평점을디코딩한다() throws {
        let stores = try FixtureLoader.decode([BossStoreSimpleResponse].self, from: "BossStoreSimpleResponseList")

        XCTAssertEqual(stores.map(\.rating), [4.26, 4.0])
    }

    func test_TH1678_TC10_평점이없는응답도_크래시없이디코딩된다() throws {
        let json = """
        [{"bossStoreId":"boss-3","isOwner":false,"name":"이름","address":{"fullAddress":null},"menus":[],"categories":[],"openStatus":{"status":"CLOSED"},"distance":10}]
        """

        let stores = try JSONDecoder().decode([BossStoreSimpleResponse].self, from: Data(json.utf8))

        XCTAssertNil(stores.first?.rating)
    }

    func test_TH1678_TC8_말풍선은_카테고리2개_평점소수1자리_거리m단위를보여준다() throws {
        let store = try XCTUnwrap(FixtureLoader.decode([BossStoreSimpleResponse].self, from: "BossStoreSimpleResponseList").first)

        let bubble = OtherStoreBubble(store: store)

        XCTAssertEqual(bubble.name, "강남 붕어빵")
        XCTAssertTrue(bubble.isOpen)
        XCTAssertEqual(bubble.statusText, "영업 중")
        XCTAssertEqual(bubble.categoriesText, "붕어빵 · 호떡")
        XCTAssertEqual(bubble.rating, 4.3)
        XCTAssertEqual(bubble.distanceText, "120m")
        XCTAssertEqual(bubble.address, "서울특별시 강남구 강남대로 390")
    }

    func test_TH1678_TC8_영업중이아니고1km이상이면_준비중과km를보여준다() throws {
        let store = try FixtureLoader.decode([BossStoreSimpleResponse].self, from: "BossStoreSimpleResponseList")[1]

        let bubble = OtherStoreBubble(store: store)

        XCTAssertFalse(bubble.isOpen)
        XCTAssertEqual(bubble.statusText, "준비 중")
        XCTAssertEqual(bubble.categoriesText, "")
        XCTAssertEqual(bubble.distanceText, "1.5km")
        XCTAssertEqual(bubble.address, "")
    }
}
