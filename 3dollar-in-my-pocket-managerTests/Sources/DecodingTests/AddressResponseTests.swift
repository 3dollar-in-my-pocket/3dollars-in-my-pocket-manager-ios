import XCTest

@testable import _dollar_in_my_pocket_manager

final class AddressResponseTests: XCTestCase {
    func test_TH1687_TC2_주소가있으면_fullAddress로디코딩된다() throws {
        let name = "AddressByLocationResponse"

        let response = try FixtureLoader.decode(ApiResponse<AddressResponse>.self, from: name)

        XCTAssertEqual(response.data?.fullAddress, "서울특별시 강남구 역삼동 858")
    }

    func test_TH1687_TC3_주소가없는위치의빈data는_fullAddress가nil로디코딩된다() throws {
        let name = "AddressByLocationEmptyResponse"

        let response = try FixtureLoader.decode(ApiResponse<AddressResponse>.self, from: name)

        XCTAssertNotNil(response.data)
        XCTAssertNil(response.data?.fullAddress)
    }
}
