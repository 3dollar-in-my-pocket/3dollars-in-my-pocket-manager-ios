import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class MyStoreInfoViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1678_TC19_손님에게보이는내가게를누르면_가게웹링크로이동하고클릭로그를보낸다() async throws {
        let logManager = MockLogManager()
        let viewModel = try await makeLoadedViewModel(logManager: logManager)
        var routes: [MyStoreInfoViewModel.Route] = []
        viewModel.output.route.sink { routes.append($0) }.store(in: &cancellables)

        viewModel.input.didTapCustomerStoreView.send(())

        guard case .openCustomerStoreView(let url) = routes.first else {
            return XCTFail("openCustomerStoreView route 가 발행되지 않았다")
        }
        XCTAssertEqual(url.absoluteString, "https://app.dev.threedollars.co.kr/store?storeId=boss-store-1&view=expanded")
        XCTAssertEqual(logManager.sentEvents.map(\.name), [.clickCustomerStoreView])
        XCTAssertEqual(logManager.sentEvents.first?.screen, .myStoreInfo)
        XCTAssertEqual(logManager.sentEvents.first?.extraParameters?[.storeId] as? String, "boss-store-1")
    }

    @MainActor
    func test_TH1678_TC19_가게아이디가없으면_이동하지않고버튼을숨긴다() async throws {
        let store = try FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse", overriding: ["bossStoreId": ""])
        let viewModel = try await makeLoadedViewModel(store: store)
        var routes: [MyStoreInfoViewModel.Route] = []
        viewModel.output.route.sink { routes.append($0) }.store(in: &cancellables)

        viewModel.input.didTapCustomerStoreView.send(())

        XCTAssertTrue(routes.isEmpty)
        XCTAssertFalse(MyStoreInfoOverviewCell.Layout.isCustomerStoreViewVisible(store: store))
    }

    @MainActor
    private func makeLoadedViewModel(
        store: BossStoreResponse? = nil,
        logManager: MockLogManager = MockLogManager()
    ) async throws -> MyStoreInfoViewModel {
        let storeRepository = MockStoreRepository()
        storeRepository.fetchMyStoreResult = .success(try store ?? FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse"))
        let viewModel = MyStoreInfoViewModel(dependency: .init(
            storeRepository: storeRepository,
            logManager: logManager,
            customerStoreBaseUrl: "https://app.dev.threedollars.co.kr/store"
        ))
        let loaded = expectation(description: "dataSource")
        viewModel.output.dataSource.first().sink { _ in loaded.fulfill() }.store(in: &cancellables)
        viewModel.input.load.send(())
        await fulfillment(of: [loaded], timeout: 1)
        return viewModel
    }
}
