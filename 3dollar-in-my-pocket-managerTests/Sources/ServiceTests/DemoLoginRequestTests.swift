import XCTest

@testable import _dollar_in_my_pocket_manager

final class DemoLoginRequestTests: XCTestCase {
    func test_TH1514_TC1_데모로그인요청은_code를쿼리파라미터로보낸다() throws {
        let request = try DemoLoginRequest(code: "demo-code").asURLRequest()

        let queryItems = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems }

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.url?.path, "/boss/login/demo")
        XCTAssertEqual(queryItems, [URLQueryItem(name: "code", value: "demo-code")])
        XCTAssertNil(request.httpBody)
    }
}
