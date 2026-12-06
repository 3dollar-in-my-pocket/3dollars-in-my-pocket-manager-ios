import CoreLocation
import XCTest

@testable import _dollar_in_my_pocket_manager

final class AddressApiTests: XCTestCase {
    func test_TH1687_TC1_좌표주소조회API는_bylocation경로에GET과위경도를쓴다() {
        let api = AddressApi.getAddressByLocation(location: CLLocation(latitude: 37.4979, longitude: 127.0276))

        let path = api.path
        let method = api.method

        XCTAssertEqual(path, "/v1/addresses/by-location")
        XCTAssertEqual(method, .get)
        XCTAssertEqual(api.parameters?["latitude"] as? Double, 37.4979)
        XCTAssertEqual(api.parameters?["longitude"] as? Double, 127.0276)
        XCTAssertTrue(api.baseUrl.hasSuffix("/boss"))
    }
}
