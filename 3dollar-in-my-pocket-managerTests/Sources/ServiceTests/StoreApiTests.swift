import CoreLocation
import XCTest

@testable import _dollar_in_my_pocket_manager

final class StoreApiTests: XCTestCase {
    private let mapLocation = CLLocation(latitude: 37.5006, longitude: 127.0364)
    private let deviceLocation = CLLocation(latitude: 37.4979, longitude: 127.0276)

    func test_TH1721_TC1_주변가게조회에기기위치가있으면_기기위치헤더를보낸다() {
        let api = StoreApi.fetchAroundStores(location: mapLocation, deviceLocation: deviceLocation, distance: 1)

        let headers = api.headers

        XCTAssertEqual(headers.value(for: "X-Device-Latitude"), "37.4979")
        XCTAssertEqual(headers.value(for: "X-Device-Longitude"), "127.0276")
        XCTAssertEqual(api.parameters?["mapLatitude"] as? Double, 37.5006)
        XCTAssertEqual(api.parameters?["mapLongitude"] as? Double, 127.0364)
        XCTAssertEqual(api.parameters?["distanceKm"] as? Int, 1)
    }

    func test_TH1721_TC2_주변가게조회에기기위치가없으면_기기위치헤더를보내지않는다() {
        let api = StoreApi.fetchAroundStores(location: mapLocation, deviceLocation: nil, distance: 1)

        let headers = api.headers

        XCTAssertNil(headers.value(for: "X-Device-Latitude"))
        XCTAssertNil(headers.value(for: "X-Device-Longitude"))
    }
}
