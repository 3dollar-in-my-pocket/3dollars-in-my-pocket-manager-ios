import XCTest

@testable import _dollar_in_my_pocket_manager

final class SnsLinkResponseTests: XCTestCase {
    func test_TH1653_TC2_연결목록응답을디코딩하면_모르는플랫폼은항목에서빠진다() throws {
        let response = try FixtureLoader.decode(ApiResponse<SnsLinkListResponse>.self, from: "SnsLinkListResponse")
        let contents = try XCTUnwrap(response.data?.contents)

        let items = contents.compactMap(SnsLinkItem.init(response:))

        XCTAssertEqual(contents.count, 4)
        XCTAssertEqual(items.map(\.id), ["1789234501234567890", "1789234509876543210", "1789234512345678901"])
        XCTAssertEqual(items.map(\.status), [.connected, .expired, .connected])
        XCTAssertEqual(items.map(\.platform), [.threads, .threads, .instagram])
    }
}
