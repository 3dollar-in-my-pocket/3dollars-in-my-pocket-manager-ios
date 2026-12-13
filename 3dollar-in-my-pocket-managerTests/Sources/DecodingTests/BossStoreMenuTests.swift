import XCTest

@testable import _dollar_in_my_pocket_manager

final class BossStoreMenuTests: XCTestCase {
    func test_TH1678_TC27_메뉴응답의개수를디코딩하고없으면nil이다() throws {
        let json = #"[{"name":"팥붕어빵","price":2000,"count":5,"imageUrl":"https://example.com/1.png"},{"name":"슈크림","price":1000,"imageUrl":null}]"#
        let menus = try JSONDecoder().decode([BossStoreMenu].self, from: Data(json.utf8))

        XCTAssertEqual(menus.map(\.count), [5, nil])
    }

    func test_TH1678_TC27_개수가없으면요청에count를보내지않고있으면보낸다() throws {
        let withoutCount = try encodedObject(BossStoreMenu(image: BossStoreImage(imageUrl: "https://example.com/1.png"), name: "팥붕어빵", price: 2000))
        let withCount = try encodedObject(BossStoreMenu(image: BossStoreImage(imageUrl: "https://example.com/1.png"), name: "팥붕어빵", price: 2000, count: 5))

        XCTAssertNil(withoutCount["count"])
        XCTAssertEqual(withCount["count"] as? Int, 5)
    }

    func test_TH1728_TC3_사진없는메뉴는요청에imageUrl을보내지않고_null응답도디코딩한다() throws {
        let encoded = try encodedObject(BossStoreMenu(name: "어묵", price: 1000))
        let json = #"[{"name":"어묵","price":1000,"imageUrl":null},{"name":"떡볶이","price":3000}]"#
        let menus = try JSONDecoder().decode([BossStoreMenu].self, from: Data(json.utf8))

        XCTAssertNil(encoded["imageUrl"])
        XCTAssertEqual(encoded["name"] as? String, "어묵")
        XCTAssertEqual(menus.map { $0.image?.imageUrl }, [nil, nil])
    }

    private func encodedObject(_ menu: BossStoreMenu) throws -> [String: Any] {
        let data = try JSONEncoder().encode(menu)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}
