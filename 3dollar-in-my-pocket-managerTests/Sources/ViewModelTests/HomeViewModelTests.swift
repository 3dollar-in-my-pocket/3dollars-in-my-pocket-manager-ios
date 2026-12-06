import CoreLocation
import XCTest

@testable import _dollar_in_my_pocket_manager

final class HomeViewModelTests: XCTestCase {
    private let gangnamStationLatitude = 37.498
    private let gangnamStationLongitude = 127.028
    private let accuracy = 0.001

    func test_TH1703_TC1_강남역좌표는_위도37도경도127도다() {
        let coordinate = CLLocation.gangnamStation.coordinate

        XCTAssertEqual(coordinate.latitude, gangnamStationLatitude, accuracy: accuracy)
        XCTAssertEqual(coordinate.longitude, gangnamStationLongitude, accuracy: accuracy)
    }

    @MainActor
    func test_TH1703_TC2_현재위치를못얻으면_카메라와내위치와주소요청이강남역좌표로나간다() async throws {
        let locationRequester = MockLocationRequester()
        locationRequester.result = .failure(LocationError.denied)
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(AddressResponse(fullAddress: "서울 강남구 강남대로 396"))
        let viewModel = HomeViewModel(dependency: .init(
            addressRepository: addressRepository,
            locationManager: locationRequester,
            logManager: MockLogManager()
        ))

        viewModel.input.didTapCurrentLocation.send(())

        try await waitUntil { viewModel.output.address.value == "서울 강남구 강남대로 396" }
        let cameraLocation = try XCTUnwrap(viewModel.output.cameraLocation.value).coordinate
        let myLocation = try XCTUnwrap(viewModel.output.myLocation.value).coordinate
        let searchAddressCall = try XCTUnwrap(addressRepository.requestedCoordinates.first)
        XCTAssertEqual(cameraLocation.latitude, gangnamStationLatitude, accuracy: accuracy)
        XCTAssertEqual(cameraLocation.longitude, gangnamStationLongitude, accuracy: accuracy)
        XCTAssertEqual(myLocation.latitude, gangnamStationLatitude, accuracy: accuracy)
        XCTAssertEqual(myLocation.longitude, gangnamStationLongitude, accuracy: accuracy)
        XCTAssertEqual(searchAddressCall.latitude, gangnamStationLatitude, accuracy: accuracy)
        XCTAssertEqual(searchAddressCall.longitude, gangnamStationLongitude, accuracy: accuracy)
    }
}
