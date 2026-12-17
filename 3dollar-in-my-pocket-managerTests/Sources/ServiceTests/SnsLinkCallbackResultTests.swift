import XCTest

@testable import _dollar_in_my_pocket_manager

final class SnsLinkCallbackResultTests: XCTestCase {
    func test_TH1653_TC4_성공URL이면_디코딩한state와handoff를꺼낸다() throws {
        let url = try XCTUnwrap(URL(string: "dollars-manager-dev://snsLink?snsPlatform=THREADS&state=eyJzIjoxfQ.abc%2B123&handoff=q3Vb8x%2FN0cR"))

        let result = SnsLinkCallbackResult(url: url)

        XCTAssertEqual(
            result,
            .authorized(snsPlatform: "THREADS", request: SnsLinkConnectRequest(state: "eyJzIjoxfQ.abc+123", handoff: "q3Vb8x/N0cR"))
        )
    }

    func test_TH1653_TC6_result가DENIED면_취소로해석한다() throws {
        let url = try XCTUnwrap(URL(string: "dollars-manager://snsLink?snsPlatform=INSTAGRAM&result=DENIED"))

        XCTAssertEqual(SnsLinkCallbackResult(url: url), .failed(.denied))
    }

    func test_TH1653_TC6_result가EXPIRED_REQUEST면_요청만료로해석한다() throws {
        let url = try XCTUnwrap(URL(string: "dollars-manager://snsLink?snsPlatform=INSTAGRAM&result=EXPIRED_REQUEST"))

        XCTAssertEqual(SnsLinkCallbackResult(url: url), .failed(.expiredRequest))
    }

    func test_TH1653_TC6_모르는result값이면_FAILED로해석한다() throws {
        let url = try XCTUnwrap(URL(string: "dollars-manager://snsLink?snsPlatform=THREADS&result=SOMETHING_NEW"))

        XCTAssertEqual(SnsLinkCallbackResult(url: url), .failed(.failed))
    }

    func test_TH1653_TC6_handoff가없으면_연결하지않고FAILED로해석한다() throws {
        let url = try XCTUnwrap(URL(string: "dollars-manager://snsLink?snsPlatform=THREADS&state=abc"))

        XCTAssertEqual(SnsLinkCallbackResult(url: url), .failed(.failed))
    }
}
