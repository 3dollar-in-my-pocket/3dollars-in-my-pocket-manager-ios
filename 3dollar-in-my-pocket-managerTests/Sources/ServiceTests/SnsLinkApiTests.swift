import XCTest

@testable import _dollar_in_my_pocket_manager

final class SnsLinkApiTests: XCTestCase {
    func test_TH1653_TC1_연결목록조회API는_snsLinks경로와GET을쓴다() {
        let api = SnsLinkApi.fetchSnsLinks(storeId: "store-1")

        XCTAssertEqual(api.path, "/v1/boss/store/store-1/sns-links")
        XCTAssertEqual(api.method, .get)
        XCTAssertNil(api.parameters)
    }

    func test_TH1653_TC3_연동시작API는_authorization경로와POST와returnUrl바디를쓴다() {
        let api = SnsLinkApi.startSnsLinkAuthorization(
            storeId: "store-1",
            snsPlatform: "THREADS",
            input: SnsLinkAuthorizationRequest(returnUrl: "dollars-manager-dev://snsLink")
        )

        XCTAssertEqual(api.path, "/v1/boss/store/store-1/sns-link/THREADS/authorization")
        XCTAssertEqual(api.method, .post)
        XCTAssertEqual(api.parameters?["returnUrl"] as? String, "dollars-manager-dev://snsLink")
    }

    func test_TH1653_TC4_연동연결API는_플랫폼경로와POST와state_handoff바디를쓴다() {
        let api = SnsLinkApi.connectSnsLink(
            storeId: "store-1",
            snsPlatform: "INSTAGRAM",
            input: SnsLinkConnectRequest(state: "state-value", handoff: "handoff-value")
        )

        XCTAssertEqual(api.path, "/v1/boss/store/store-1/sns-link/INSTAGRAM")
        XCTAssertEqual(api.method, .post)
        XCTAssertEqual(api.parameters?["state"] as? String, "state-value")
        XCTAssertEqual(api.parameters?["handoff"] as? String, "handoff-value")
        XCTAssertEqual(api.parameters?.count, 2)
    }

    func test_TH1653_TC9_연동해제API는_snsLinkId경로와DELETE를쓴다() {
        let api = SnsLinkApi.deleteSnsLink(storeId: "store-1", snsLinkId: "link-1")

        XCTAssertEqual(api.path, "/v1/boss/store/store-1/sns-link/link-1")
        XCTAssertEqual(api.method, .delete)
        XCTAssertNil(api.parameters)
    }
}
