import Combine
import CoreLocation
import XCTest

@testable import _dollar_in_my_pocket_manager

final class HomeViewModelAddressTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1687_TC2_서버가fullAddress를주면_홈주소에그대로보인다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(AddressResponse(fullAddress: "서울특별시 강남구 역삼동 858"))
        let locationManager = StubLocationManager()
        let viewModel = makeViewModel(addressRepository: addressRepository, locationManager: locationManager)

        viewModel.input.didTapCurrentLocation.send(())

        try await waitUntil(timeout: 3) { viewModel.output.address.value == "서울특별시 강남구 역삼동 858" }
        let coordinate = try XCTUnwrap(addressRepository.requestedCoordinates.first)
        XCTAssertEqual(coordinate.latitude, locationManager.stubbedLocation.coordinate.latitude, accuracy: 0.000001)
        XCTAssertEqual(coordinate.longitude, locationManager.stubbedLocation.coordinate.longitude, accuracy: 0.000001)
    }

    @MainActor
    func test_TH1687_TC3_주소가없는위치면_주소를알수없다는기본문구가보인다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(AddressResponse(fullAddress: nil))
        let viewModel = makeViewModel(addressRepository: addressRepository)

        viewModel.input.didTapCurrentLocation.send(())

        try await waitUntil(timeout: 3) { viewModel.output.address.value == Strings.locationAddressUnknown }
    }

    @MainActor
    func test_TH1687_TC3_fullAddress가빈문자열이면_기본문구가보인다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(AddressResponse(fullAddress: ""))
        let viewModel = makeViewModel(addressRepository: addressRepository)

        viewModel.input.didTapCurrentLocation.send(())

        try await waitUntil(timeout: 3) { viewModel.output.address.value == Strings.locationAddressUnknown }
    }

    @MainActor
    func test_TH1687_TC4_주소조회가실패하면_에러알럿을띄우고이미보이는주소는유지한다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.responses = [
            .init(result: .success(AddressResponse(fullAddress: "서울특별시 강남구 역삼동 858")), delayNanoseconds: 0),
            .init(result: .failure(MockError.notStubbed()), delayNanoseconds: 0)
        ]
        let viewModel = makeViewModel(addressRepository: addressRepository)
        var errorAlertCount = 0
        viewModel.output.route
            .sink { route in
                if case .showErrorAlert = route {
                    errorAlertCount += 1
                }
            }
            .store(in: &cancellables)
        viewModel.input.didTapCurrentLocation.send(())
        try await waitUntil(timeout: 3) { viewModel.output.address.value == "서울특별시 강남구 역삼동 858" }

        viewModel.input.didTapCurrentLocation.send(())

        try await waitUntil(timeout: 3) { errorAlertCount == 1 }
        XCTAssertEqual(addressRepository.requestedCoordinates.count, 2)
        XCTAssertEqual(viewModel.output.address.value, "서울특별시 강남구 역삼동 858")
    }

    private func makeViewModel(
        addressRepository: MockAddressRepository,
        locationManager: StubLocationManager = StubLocationManager()
    ) -> HomeViewModel {
        HomeViewModel(dependency: .init(
            addressRepository: addressRepository,
            locationManager: locationManager,
            preference: Preference(name: "HomeViewModelAddressTests"),
            logManager: MockLogManager()
        ))
    }
}
