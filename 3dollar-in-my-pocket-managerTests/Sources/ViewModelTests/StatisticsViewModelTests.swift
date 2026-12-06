import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class StatisticsViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1676_TC1_내가게조회에성공하면_리뷰섹션하나만만든다() async throws {
        let viewModel = makeViewModel(fetchMyStoreResult: .success(try store(fixture: "BossStoreWithReviewsResponse")))

        viewModel.input.viewDidLoad.send(())

        try await waitUntil { viewModel.output.sections.value.isNotEmpty }
        let sections = viewModel.output.sections.value
        XCTAssertEqual(sections.count, 1)
        XCTAssertEqual(sections.first?.type, .review(totalReviewCount: 12, rating: 4.5))
        XCTAssertEqual(sections.first?.items.count, 2)
        XCTAssertTrue(sections.first?.items.allSatisfy(Self.isReviewItem) ?? false)
    }

    @MainActor
    func test_TH1676_TC2_리뷰가없으면_빈리뷰섹션하나만만든다() async throws {
        let viewModel = makeViewModel(fetchMyStoreResult: .success(try store(fixture: "BossStoreResponse")))

        viewModel.input.viewDidLoad.send(())

        try await waitUntil { viewModel.output.sections.value.isNotEmpty }
        let sections = viewModel.output.sections.value
        XCTAssertEqual(sections.count, 1)
        XCTAssertEqual(sections.first?.type, .review(totalReviewCount: 0, rating: 4.5))
        XCTAssertEqual(sections.first?.items, [.emptyReview])
    }

    func test_TH1676_TC3_내가게조회에실패하면_에러알럿Route가발행된다() async {
        let viewModel = makeViewModel(fetchMyStoreResult: .failure(ApiError.emptyData))
        let routeExpectation = expectation(description: "showErrorAlert")
        viewModel.output.route
            .sink { route in
                if case .showErrorAlert = route { routeExpectation.fulfill() }
            }
            .store(in: &cancellables)

        viewModel.input.viewDidLoad.send(())

        await fulfillment(of: [routeExpectation], timeout: 1)
        XCTAssertTrue(viewModel.output.sections.value.isEmpty)
    }

    @MainActor
    func test_TH1676_TC4_리뷰를누르면_리뷰상세Route가발행된다() async throws {
        let viewModel = makeViewModel(fetchMyStoreResult: .success(try store(fixture: "BossStoreWithReviewsResponse")))
        let routeExpectation = expectation(description: "pushReviewDetail")
        viewModel.output.route
            .sink { route in
                if case .pushReviewDetail = route { routeExpectation.fulfill() }
            }
            .store(in: &cancellables)
        viewModel.input.viewDidLoad.send(())
        try await waitUntil { viewModel.output.sections.value.isNotEmpty }

        viewModel.input.didTapReview.send(0)

        await fulfillment(of: [routeExpectation], timeout: 1)
    }

    func test_TH1676_TC4_리뷰전체보기를누르면_리뷰목록Route가발행된다() async {
        let viewModel = makeViewModel(fetchMyStoreResult: .failure(MockError.notStubbed()))
        let routeExpectation = expectation(description: "pushReviewList")
        viewModel.output.route
            .sink { route in
                if case .pushReviewList = route { routeExpectation.fulfill() }
            }
            .store(in: &cancellables)

        viewModel.input.didTapMoreReview.send(())

        await fulfillment(of: [routeExpectation], timeout: 1)
    }

    private func makeViewModel(fetchMyStoreResult: ApiResult<BossStoreResponse>) -> StatisticsViewModel {
        let storeRepository = MockStoreRepository()
        storeRepository.fetchMyStoreResult = fetchMyStoreResult
        return StatisticsViewModel(dependency: .init(
            storeRepository: storeRepository,
            reviewRepository: MockReviewRepository(),
            logManager: MockLogManager()
        ))
    }

    private func store(fixture: String) throws -> BossStoreResponse {
        try FixtureLoader.decode(BossStoreResponse.self, from: fixture)
    }

    private static func isReviewItem(_ item: StatisticsSectionItem) -> Bool {
        if case .review = item { return true }
        return false
    }
}
