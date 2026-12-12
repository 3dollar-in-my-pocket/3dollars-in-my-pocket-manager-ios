import CoreLocation
import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class HomeViewModelAroundStoreTests: XCTestCase {
    private let gangnam = CLLocation(latitude: 37.4979, longitude: 127.0276)
    private let yeoksam = CLLocation(latitude: 37.5006, longitude: 127.0364)

    @MainActor
    func test_TH1721_TC3_다른가게보기를켜면_내위치를지도좌표와기기위치로조회한다() async throws {
        let storeRepository = MockStoreRepository()
        let viewModel = makeViewModel(storeRepository: storeRepository)
        viewModel.output.myLocation.send(gangnam)

        viewModel.input.didTapShowOtherStore.send(())

        try await waitUntil(timeout: 5) { storeRepository.fetchAroundStoresRequests.count == 1 }
        let request = try XCTUnwrap(storeRepository.fetchAroundStoresRequests.first)
        XCTAssertEqual(request.location.coordinate.latitude, gangnam.coordinate.latitude, accuracy: 0.000001)
        XCTAssertEqual(request.deviceLocation?.coordinate.latitude ?? 0, gangnam.coordinate.latitude, accuracy: 0.000001)
        XCTAssertEqual(request.deviceLocation?.coordinate.longitude ?? 0, gangnam.coordinate.longitude, accuracy: 0.000001)
    }

    @MainActor
    func test_TH1721_TC4_지도를옮기면_지도좌표는카메라위치로기기위치는내위치로조회한다() async throws {
        let storeRepository = MockStoreRepository()
        let viewModel = makeViewModel(storeRepository: storeRepository)
        viewModel.output.myLocation.send(gangnam)
        viewModel.input.didTapShowOtherStore.send(())
        try await waitUntil(timeout: 5) { storeRepository.fetchAroundStoresRequests.count == 1 }

        viewModel.input.moveCamera.send(yeoksam)

        try await waitUntil(timeout: 5) { storeRepository.fetchAroundStoresRequests.count == 2 }
        let request = try XCTUnwrap(storeRepository.fetchAroundStoresRequests.last)
        XCTAssertEqual(request.location.coordinate.latitude, yeoksam.coordinate.latitude, accuracy: 0.000001)
        XCTAssertEqual(request.location.coordinate.longitude, yeoksam.coordinate.longitude, accuracy: 0.000001)
        XCTAssertEqual(request.deviceLocation?.coordinate.latitude ?? 0, gangnam.coordinate.latitude, accuracy: 0.000001)
        XCTAssertEqual(request.deviceLocation?.coordinate.longitude ?? 0, gangnam.coordinate.longitude, accuracy: 0.000001)
    }

    private func makeViewModel(storeRepository: MockStoreRepository) -> HomeViewModel {
        storeRepository.fetchAroundStoresResult = .success([])
        let preferenceRepository = MockPreferenceRepository()
        preferenceRepository.fetchPreferenceResult = .success(.init(retainLocationOnClose: false, autoOpenCloseControl: false))
        return HomeViewModel(dependency: .init(
            addressRepository: MockAddressRepository(),
            storeRepository: storeRepository,
            preferenceRepository: preferenceRepository,
            preference: Preference(name: "HomeViewModelAroundStoreTests"),
            logManager: MockLogManager()
        ))
    }
}
