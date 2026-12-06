import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class ReviewListEmptyViewModelTests: XCTestCase {
    @MainActor
    func test_TH1678_TC35_첫페이지가비고다음페이지가없으면_빈상태항목을보여준다() async throws {
        let viewModel = try makeViewModel(reviews: makeReviews(contentsJson: "[]", hasMore: false))

        viewModel.input.firstLoad.send(())

        let items = try await reviewListItems(of: viewModel)
        XCTAssertEqual(items, [.empty])
    }

    @MainActor
    func test_TH1678_TC35_리뷰가있으면_빈상태항목을넣지않는다() async throws {
        let reviews = try FixtureLoader.decode(ContentListWithCursor<StoreReviewResponse>.self, from: "StoreReviewListResponse")
        let viewModel = try makeViewModel(reviews: reviews)

        viewModel.input.firstLoad.send(())

        let items = try await reviewListItems(of: viewModel)
        XCTAssertEqual(items.count, 1)
        XCTAssertFalse(items.contains(.empty))
    }

    @MainActor
    func test_TH1678_TC35_첫페이지가비어도다음페이지가있으면_빈상태항목을넣지않는다() async throws {
        let viewModel = try makeViewModel(reviews: makeReviews(contentsJson: "[]", hasMore: true))

        viewModel.input.firstLoad.send(())

        let items = try await reviewListItems(of: viewModel)
        XCTAssertEqual(items, [])
    }

    @MainActor
    func test_TH1678_TC35_정렬을바꿔다시불러오는동안_빈상태항목이끼어들지않는다() async throws {
        let reviews = try FixtureLoader.decode(ContentListWithCursor<StoreReviewResponse>.self, from: "StoreReviewListResponse")
        let viewModel = try makeViewModel(reviews: reviews)
        var emittedItems: [[ReviewListSectionItem]] = []
        let cancellable = viewModel.output.dataSource
            .sink { sections in
                emittedItems.append(sections.last?.items ?? [])
            }
        viewModel.input.firstLoad.send(())
        _ = try await reviewListItems(of: viewModel)

        viewModel.input.didTapSortType.send(.highestRating)

        try await waitUntil(timeout: 5) { emittedItems.count >= 3 }
        XCTAssertFalse(emittedItems.contains { $0.contains(.empty) })
        XCTAssertEqual(viewModel.output.dataSource.value.last?.items.count, 1)
        cancellable.cancel()
    }

    @MainActor
    func test_TH1678_TC35_불러오기전에는_목록을그리지않는다() {
        let viewModel = ReviewListViewModel(dependency: .init(
            reviewRepository: MockReviewRepository(),
            storeRepository: MockStoreRepository(),
            preference: makePreference()
        ))

        XCTAssertTrue(viewModel.output.dataSource.value.isEmpty)
    }

    private func makeViewModel(reviews: ContentListWithCursor<StoreReviewResponse>) throws -> ReviewListViewModel {
        let reviewRepository = MockReviewRepository()
        reviewRepository.fetchReviewsResult = .success(reviews)
        let storeRepository = MockStoreRepository()
        storeRepository.fetchMyStoreResult = .success(try FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse"))
        return ReviewListViewModel(dependency: .init(
            reviewRepository: reviewRepository,
            storeRepository: storeRepository,
            preference: makePreference()
        ))
    }

    private func makePreference() -> Preference {
        let preference = Preference(name: "TH1678-review-list-empty")
        preference.storeId = "boss-store-1"
        return preference
    }

    private func makeReviews(contentsJson: String, hasMore: Bool) throws -> ContentListWithCursor<StoreReviewResponse> {
        let json = "{\"contents\": \(contentsJson), \"cursor\": {\"hasMore\": \(hasMore), \"nextCursor\": \(hasMore ? "\"next\"" : "null")}}"
        return try JSONDecoder().decode(ContentListWithCursor<StoreReviewResponse>.self, from: Data(json.utf8))
    }

    @MainActor
    private func reviewListItems(of viewModel: ReviewListViewModel) async throws -> [ReviewListSectionItem] {
        try await waitUntil(timeout: 5) { viewModel.output.dataSource.value.count == 2 }
        return viewModel.output.dataSource.value.last?.items ?? []
    }
}
