import XCTest

@testable import _dollar_in_my_pocket_manager

final class CategoryApiTests: XCTestCase {
    func test_TH1675_TC1_카테고리조회API는_v2storecategories경로와GET을쓰고_파라미터가없다() {
        let api = CategoryApi.fetchCategories

        XCTAssertEqual(api.path, "/v2/store-categories")
        XCTAssertEqual(api.method, .get)
        XCTAssertNil(api.parameters)
        XCTAssertEqual(api.baseUrl + api.path, Bundle.apiURL + "/boss/v2/store-categories")
    }
}
