import CoreLocation
import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class HomeViewModelBubbleAddressTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()
    private let gangnam = CLLocation(latitude: 37.4979, longitude: 127.0276)
    private let yeoksam = CLLocation(latitude: 37.5006, longitude: 127.0364)

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1678_TC11_자동변경이꺼져있고영업전이면_자동변경안내가보인다() async throws {
        let viewModel = try makeViewModel(isOpen: false, autoOpenCloseControl: false)

        viewModel.input.load.send(())

        try await waitUntil(timeout: 5) { viewModel.output.isShowAutoOpenCloseGuide.value }
    }

    @MainActor
    func test_TH1678_TC11_자동변경이켜져있으면_자동변경안내가숨겨진다() async throws {
        let preferenceRepository = MockPreferenceRepository()
        preferenceRepository.fetchPreferenceResult = .success(.init(retainLocationOnClose: false, autoOpenCloseControl: true))
        let viewModel = try makeViewModel(isOpen: false, preferenceRepository: preferenceRepository)
        let guideValues = recordGuideValues(of: viewModel)

        viewModel.input.load.send(())

        try await waitUntil(timeout: 5) { preferenceRepository.fetchPreferenceCallCount == 1 }
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertFalse(guideValues.values.contains(true))
    }

    @MainActor
    func test_TH1678_TC11_영업중이면_자동변경이꺼져있어도_안내가숨겨진다() async throws {
        let preferenceRepository = MockPreferenceRepository()
        preferenceRepository.fetchPreferenceResult = .success(.init(retainLocationOnClose: false, autoOpenCloseControl: false))
        let viewModel = try makeViewModel(isOpen: true, preferenceRepository: preferenceRepository)
        let guideValues = recordGuideValues(of: viewModel)

        viewModel.input.load.send(())

        try await waitUntil(timeout: 5) { preferenceRepository.fetchPreferenceCallCount == 1 }
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertFalse(guideValues.values.contains(true))
    }

    @MainActor
    func test_TH1678_TC12_자동변경안내를누르면_영업설정으로이동하고클릭로그를보낸다() throws {
        let logManager = MockLogManager()
        let viewModel = try makeViewModel(isOpen: false, logManager: logManager)
        var routes: [HomeViewModel.Route] = []
        viewModel.output.route.sink { routes.append($0) }.store(in: &cancellables)

        viewModel.input.didTapAutoOpenCloseGuide.send(())

        guard case .pushOperationSetting = routes.first else {
            return XCTFail("pushOperationSetting route 가 발행되지 않았다")
        }
        XCTAssertEqual(logManager.sentEvents.map(\.name), [.clickAutoOpenCloseSettingGuide])
        XCTAssertEqual(logManager.sentEvents.first?.screen, .home)
    }

    @MainActor
    func test_TH1678_TC13_영업설정에서자동변경을켜고돌아오면_안내가사라진다() async throws {
        let preferenceRepository = MockPreferenceRepository()
        preferenceRepository.fetchPreferenceResult = .success(.init(retainLocationOnClose: false, autoOpenCloseControl: false))
        let viewModel = try makeViewModel(isOpen: false, preferenceRepository: preferenceRepository)
        viewModel.input.load.send(())
        try await waitUntil(timeout: 5) { viewModel.output.isShowAutoOpenCloseGuide.value }

        preferenceRepository.fetchPreferenceResult = .success(.init(retainLocationOnClose: false, autoOpenCloseControl: true))
        viewModel.input.load.send(())

        try await waitUntil(timeout: 5) { !viewModel.output.isShowAutoOpenCloseGuide.value }
    }

    @MainActor
    func test_TH1678_TC8_다른가게마커를누르면_그가게말풍선이선택된다() async throws {
        let viewModel = try await makeViewModelWithAroundStores()

        viewModel.input.didTapOtherStoreMarker.send("boss-2")

        XCTAssertEqual(viewModel.output.selectedOtherStore.value?.bossStoreId, "boss-2")
        viewModel.input.didTapOtherStoreMarker.send("boss-1")
        XCTAssertEqual(viewModel.output.selectedOtherStore.value?.bossStoreId, "boss-1")
    }

    @MainActor
    func test_TH1678_TC9_빈지도를누르면_말풍선이닫힌다() async throws {
        let viewModel = try await makeViewModelWithAroundStores()
        viewModel.input.didTapOtherStoreMarker.send("boss-1")

        viewModel.input.didTapMap.send(())

        XCTAssertNil(viewModel.output.selectedOtherStore.value)
    }

    @MainActor
    func test_TH1678_TC9_다른가게보기를끄면_말풍선이닫힌다() async throws {
        let viewModel = try await makeViewModelWithAroundStores()
        viewModel.input.didTapOtherStoreMarker.send("boss-1")

        viewModel.input.didTapShowOtherStore.send(())

        XCTAssertFalse(viewModel.output.isShowOtherStore.value)
        XCTAssertNil(viewModel.output.selectedOtherStore.value)
    }

    @MainActor
    func test_TH1678_TC15_영업전에카메라가멈추면_디바운스뒤가운데좌표의주소를조회한다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(.init(fullAddress: "서울특별시 강남구 역삼동"))
        let viewModel = try makeViewModel(isOpen: false, addressRepository: addressRepository)

        viewModel.input.cameraIdle.send(yeoksam)

        XCTAssertTrue(addressRepository.requestedCoordinates.isEmpty)
        try await waitUntil(timeout: 5) { viewModel.output.address.value == "서울특별시 강남구 역삼동" }
        XCTAssertEqual(addressRepository.requestedCoordinates.count, 1)
        XCTAssertEqual(addressRepository.requestedCoordinates.first?.latitude ?? 0, yeoksam.coordinate.latitude, accuracy: 0.000001)
    }

    @MainActor
    func test_TH1678_TC15_현재위치를받기전에카메라가멈추면_주소를조회하지않는다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(.init(fullAddress: "주소"))
        let viewModel = try makeViewModel(isOpen: false, addressRepository: addressRepository, debounceMilliseconds: 10, hasMyLocation: false)

        viewModel.input.cameraIdle.send(yeoksam)
        try await Task.sleep(nanoseconds: 200_000_000)

        XCTAssertTrue(addressRepository.requestedCoordinates.isEmpty)
        XCTAssertEqual(viewModel.output.address.value, "")
    }

    @MainActor
    func test_TH1678_TC16_디바운스안에카메라가다시움직이면_조회하지않는다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(.init(fullAddress: "주소"))
        let viewModel = try makeViewModel(isOpen: false, addressRepository: addressRepository, debounceMilliseconds: 100)

        viewModel.input.cameraIdle.send(gangnam)
        viewModel.input.cameraWillMove.send(())
        try await Task.sleep(nanoseconds: 300_000_000)

        XCTAssertTrue(addressRepository.requestedCoordinates.isEmpty)
    }

    @MainActor
    func test_TH1678_TC16_직전조회좌표와30m이내면_다시조회하지않는다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(.init(fullAddress: "주소"))
        let viewModel = try makeViewModel(isOpen: false, addressRepository: addressRepository)
        let nearGangnam = CLLocation(latitude: gangnam.coordinate.latitude + 0.0002, longitude: gangnam.coordinate.longitude)

        viewModel.input.cameraIdle.send(gangnam)
        try await waitUntil(timeout: 5) { addressRepository.requestedCoordinates.count == 1 }
        viewModel.input.cameraIdle.send(nearGangnam)
        try await Task.sleep(nanoseconds: 200_000_000)
        viewModel.input.cameraIdle.send(yeoksam)
        try await waitUntil(timeout: 5) { addressRepository.requestedCoordinates.count == 2 }

        XCTAssertLessThan(gangnam.distance(from: nearGangnam), 30)
        XCTAssertEqual(addressRepository.requestedCoordinates.last?.latitude ?? 0, yeoksam.coordinate.latitude, accuracy: 0.000001)
    }

    @MainActor
    func test_TH1678_TC17_영업중이면_지도를옮겨도영업위치주소를조회한다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.defaultResult = .success(.init(fullAddress: "영업 위치 주소"))
        let viewModel = try makeViewModel(isOpen: true, addressRepository: addressRepository)
        viewModel.output.store.send(try makeStore(isOpen: true))

        viewModel.input.cameraIdle.send(yeoksam)

        try await waitUntil(timeout: 5) { addressRepository.requestedCoordinates.count == 1 }
        let requested = try XCTUnwrap(addressRepository.requestedCoordinates.first)
        XCTAssertEqual(requested.latitude, 37.4979, accuracy: 0.000001)
        XCTAssertEqual(requested.longitude, 127.0276, accuracy: 0.000001)
    }

    @MainActor
    func test_TH1678_TC18_먼저보낸요청이늦게와도_마지막요청의주소를보여준다() async throws {
        let addressRepository = MockAddressRepository()
        addressRepository.responses = [
            .init(result: .success(.init(fullAddress: "늦게 온 첫 주소")), delayNanoseconds: 400_000_000),
            .init(result: .success(.init(fullAddress: "두 번째 주소")), delayNanoseconds: 0)
        ]
        let viewModel = try makeViewModel(isOpen: false, addressRepository: addressRepository, debounceMilliseconds: 10)

        viewModel.input.cameraIdle.send(gangnam)
        try await waitUntil(timeout: 5) { addressRepository.requestedCoordinates.count == 1 }
        viewModel.input.cameraIdle.send(yeoksam)
        try await waitUntil(timeout: 5) { viewModel.output.address.value == "두 번째 주소" }
        try await Task.sleep(nanoseconds: 500_000_000)

        XCTAssertEqual(viewModel.output.address.value, "두 번째 주소")
    }

    private func recordGuideValues(of viewModel: HomeViewModel) -> RecordedValues<Bool> {
        let recorded = RecordedValues<Bool>()
        viewModel.output.isShowAutoOpenCloseGuide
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
    private func makeViewModelWithAroundStores() async throws -> HomeViewModel {
        let storeRepository = MockStoreRepository()
        storeRepository.fetchAroundStoresResult = .success(
            try FixtureLoader.decode([BossStoreSimpleResponse].self, from: "BossStoreSimpleResponseList")
        )
        let viewModel = try makeViewModel(isOpen: false, storeRepository: storeRepository)
        let storesLoaded = expectation(description: "aroundStores")
        viewModel.output.aroundStores.filter { !$0.isEmpty }.first().sink { _ in storesLoaded.fulfill() }.store(in: &cancellables)
        viewModel.input.didTapShowOtherStore.send(())
        viewModel.input.moveCamera.send(gangnam)
        await fulfillment(of: [storesLoaded], timeout: 1)
        return viewModel
    }

    private func makeViewModel(
        isOpen: Bool,
        autoOpenCloseControl: Bool = false,
        storeRepository: MockStoreRepository = MockStoreRepository(),
        preferenceRepository: MockPreferenceRepository? = nil,
        addressRepository: MockAddressRepository = MockAddressRepository(),
        logManager: MockLogManager = MockLogManager(),
        debounceMilliseconds: Int = 50,
        hasMyLocation: Bool = true
    ) throws -> HomeViewModel {
        if case .failure = storeRepository.fetchMyStoreResult {
            storeRepository.fetchMyStoreResult = .success(try makeStore(isOpen: isOpen))
        }
        let preferenceRepository = preferenceRepository ?? {
            let repository = MockPreferenceRepository()
            repository.fetchPreferenceResult = .success(.init(retainLocationOnClose: false, autoOpenCloseControl: autoOpenCloseControl))
            return repository
        }()
        let viewModel = HomeViewModel(dependency: .init(
            addressRepository: addressRepository,
            storeRepository: storeRepository,
            preferenceRepository: preferenceRepository,
            preference: Preference(name: "HomeViewModelBubbleAddressTests"),
            logManager: logManager,
            addressDebounceInterval: .milliseconds(debounceMilliseconds)
        ))
        if hasMyLocation {
            viewModel.output.myLocation.send(gangnam)
        }
        return viewModel
    }
}

private final class RecordedValues<Value> {
    var values: [Value] = []
}
