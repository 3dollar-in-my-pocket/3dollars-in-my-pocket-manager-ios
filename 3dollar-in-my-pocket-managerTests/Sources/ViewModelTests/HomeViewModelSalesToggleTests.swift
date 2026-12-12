import CoreLocation
import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class HomeViewModelSalesToggleTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()
    private let gangnam = CLLocation(latitude: 37.4979, longitude: 127.0276)
    private let yeoksam = CLLocation(latitude: 37.5006, longitude: 127.0364)

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1722_TC1_자동변경이켜져있고영업전이면_영업시작대신자동변경안내를띄운다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.openStoreResult = .success("")
        let viewModel = try await makeLoadedViewModel(isOpen: false, autoOpenCloseControl: true, storeRepository: storeRepository)
        let routes = recordRoutes(of: viewModel)

        viewModel.input.didTapSalesToggle.send(())
        try await Task.sleep(nanoseconds: 100_000_000)

        XCTAssertEqual(routes.values.count, 1)
        guard case .presentAutoAlert = routes.values.first else {
            return XCTFail("presentAutoAlert route 가 발행되지 않았다")
        }
        XCTAssertEqual(storeRepository.openStoreCallCount, 0)
        XCTAssertEqual(viewModel.output.store.value?.openStatus.status, .closed)
    }

    @MainActor
    func test_TH1722_TC1_자동변경이켜져있으면_영업위치를벗어나도_위치안내대신자동변경안내를띄운다() async throws {
        let storeRepository = MockStoreRepository()
        let viewModel = try await makeLoadedViewModel(isOpen: false, autoOpenCloseControl: true, storeRepository: storeRepository)
        viewModel.input.moveCamera.send(yeoksam)
        let routes = recordRoutes(of: viewModel)

        viewModel.input.didTapSalesToggle.send(())

        XCTAssertEqual(routes.values.count, 1)
        guard case .presentAutoAlert = routes.values.first else {
            return XCTFail("presentAutoAlert route 가 발행되지 않았다")
        }
        XCTAssertEqual(storeRepository.openStoreCallCount, 0)
    }

    @MainActor
    func test_TH1722_TC2_자동변경이켜져있고영업중이면_영업종료대신자동변경안내를띄운다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.closeStoreResult = .success("")
        let viewModel = try await makeLoadedViewModel(isOpen: true, autoOpenCloseControl: true, storeRepository: storeRepository)
        let routes = recordRoutes(of: viewModel)

        viewModel.input.didTapSalesToggle.send(())
        try await Task.sleep(nanoseconds: 100_000_000)

        XCTAssertEqual(routes.values.count, 1)
        guard case .presentAutoAlert = routes.values.first else {
            return XCTFail("presentAutoAlert route 가 발행되지 않았다")
        }
        XCTAssertEqual(storeRepository.closeStoreCallCount, 0)
        XCTAssertEqual(viewModel.output.store.value?.openStatus.status, .open)
    }

    @MainActor
    func test_TH1722_TC3_자동변경이꺼져있고영업위치안이면_영업을시작한다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.openStoreResult = .success("")
        let viewModel = try await makeLoadedViewModel(isOpen: false, autoOpenCloseControl: false, storeRepository: storeRepository)
        let routes = recordRoutes(of: viewModel)

        viewModel.input.didTapSalesToggle.send(())

        try await waitUntil(timeout: 5) { viewModel.output.store.value?.openStatus.status == .open }
        XCTAssertEqual(storeRepository.openStoreCallCount, 1)
        XCTAssertTrue(routes.values.isEmpty)
    }

    @MainActor
    func test_TH1722_TC4_자동변경이꺼져있고영업위치를벗어나면_위치안내를띄운다() async throws {
        let storeRepository = MockStoreRepository()
        let viewModel = try await makeLoadedViewModel(isOpen: false, autoOpenCloseControl: false, storeRepository: storeRepository)
        viewModel.input.moveCamera.send(yeoksam)
        let routes = recordRoutes(of: viewModel)

        viewModel.input.didTapSalesToggle.send(())

        guard case .showInvalidPositionAlert = routes.values.first else {
            return XCTFail("showInvalidPositionAlert route 가 발행되지 않았다")
        }
        XCTAssertEqual(storeRepository.openStoreCallCount, 0)
    }

    @MainActor
    func test_TH1722_TC5_자동변경이꺼져있고영업중이면_영업을종료한다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.closeStoreResult = .success("")
        let viewModel = try await makeLoadedViewModel(isOpen: true, autoOpenCloseControl: false, storeRepository: storeRepository)
        let routes = recordRoutes(of: viewModel)

        viewModel.input.didTapSalesToggle.send(())

        try await waitUntil(timeout: 5) { viewModel.output.store.value?.openStatus.status == .closed }
        XCTAssertEqual(storeRepository.closeStoreCallCount, 1)
        XCTAssertTrue(routes.values.isEmpty)
    }

    private func recordRoutes(of viewModel: HomeViewModel) -> RecordedRoutes {
        let recorded = RecordedRoutes()
        viewModel.output.route
            .sink { recorded.values.append($0) }
            .store(in: &cancellables)
        return recorded
    }

    private func makeStore(isOpen: Bool) throws -> BossStoreResponse {
        var store = try FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse")
        store.openStatus.status = isOpen ? .open : .closed
        return store
    }

    @MainActor
    private func makeLoadedViewModel(
        isOpen: Bool,
        autoOpenCloseControl: Bool,
        storeRepository: MockStoreRepository
    ) async throws -> HomeViewModel {
        storeRepository.fetchMyStoreResult = .success(try makeStore(isOpen: isOpen))
        let preferenceRepository = MockPreferenceRepository()
        preferenceRepository.fetchPreferenceResult = .success(.init(
            retainLocationOnClose: false,
            autoOpenCloseControl: autoOpenCloseControl
        ))
        let locationRequester = MockLocationRequester()
        locationRequester.result = .success(gangnam)
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(.init(fullAddress: "서울 강남구"))
        let viewModel = HomeViewModel(dependency: .init(
            addressRepository: addressRepository,
            storeRepository: storeRepository,
            preferenceRepository: preferenceRepository,
            locationManager: locationRequester,
            preference: Preference(name: "HomeViewModelSalesToggleTests"),
            logManager: MockLogManager(),
            addressDebounceInterval: .milliseconds(10)
        ))

        viewModel.input.load.send(())

        try await waitUntil(timeout: 5) {
            preferenceRepository.fetchPreferenceCallCount == 1 && viewModel.output.myLocation.value != nil
        }
        try await Task.sleep(nanoseconds: 100_000_000)
        return viewModel
    }
}

private final class RecordedRoutes {
    var values: [HomeViewModel.Route] = []
}
