import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class StorePostRefreshViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1765_TC1_소식이있을때당기면_첫페이지를다시불러와목록을교체한다() async throws {
        let repository = MockStorePostRepository()
        let viewModel = try await loadedViewModel(repository: repository, postIds: ["old-1", "old-2"])
        repository.fetchPostListResult = .success(try makeResponse(postIds: ["new-1", "old-1", "old-2"]))

        viewModel.input.refresh.send(())

        XCTAssertTrue(viewModel.output.isRefreshing.value)
        try await waitUntil(timeout: 5) { !viewModel.output.isRefreshing.value }
        XCTAssertEqual(postIds(viewModel), ["new-1", "old-1", "old-2"])
        XCTAssertEqual(repository.fetchPostListCursors, [nil, nil])
    }

    @MainActor
    func test_TH1765_TC2_소식이없을때당기면_다시불러와새소식을보여준다() async throws {
        let repository = MockStorePostRepository()
        let viewModel = try await loadedViewModel(repository: repository, postIds: [])
        repository.fetchPostListResult = .success(try makeResponse(postIds: ["new-1"]))

        viewModel.input.refresh.send(())

        try await waitUntil(timeout: 5) { !viewModel.output.isRefreshing.value }
        XCTAssertEqual(postIds(viewModel), ["new-1"])
    }

    @MainActor
    func test_TH1765_TC3_새로고침이실패하면_알럿을띄우고목록과다음페이지를유지한다() async throws {
        let repository = MockStorePostRepository()
        let viewModel = try await loadedViewModel(repository: repository, postIds: ["old-1"], nextCursor: "page-2")
        var errorCount = 0
        viewModel.output.route
            .sink { route in
                if case .showErrorAlert = route {
                    errorCount += 1
                }
            }
            .store(in: &cancellables)
        repository.fetchPostListResult = .failure(MockError.notStubbed())

        viewModel.input.refresh.send(())

        try await waitUntil(timeout: 5) { !viewModel.output.isRefreshing.value }
        XCTAssertEqual(errorCount, 1)
        XCTAssertEqual(postIds(viewModel), ["old-1"])

        repository.fetchPostListResult = .success(try makeResponse(postIds: ["old-2"]))
        viewModel.input.cellWillDisplay.send(0)

        try await waitUntil(timeout: 5) { self.postIds(viewModel) == ["old-1", "old-2"] }
        XCTAssertEqual(repository.fetchPostListCursors, [nil, nil, "page-2"])
    }

    @MainActor
    func test_TH1765_TC4_다음페이지요청중에당기면_늦은응답을목록에붙이지않는다() async throws {
        let repository = MockStorePostRepository()
        let viewModel = try await loadedViewModel(repository: repository, postIds: ["old-1"], nextCursor: "page-2")
        repository.fetchPostListResult = .success(try makeResponse(postIds: ["old-2"]))
        repository.fetchPostListDelayNanoseconds = 300_000_000
        viewModel.input.cellWillDisplay.send(0)
        try await waitUntil(timeout: 5) { repository.fetchPostListCursors.count == 2 }

        repository.fetchPostListResult = .success(try makeResponse(postIds: ["new-1", "old-1"]))
        viewModel.input.refresh.send(())
        viewModel.input.cellWillDisplay.send(0)

        try await waitUntil(timeout: 5) { !viewModel.output.isRefreshing.value }
        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertEqual(postIds(viewModel), ["new-1", "old-1"])
        XCTAssertEqual(repository.fetchPostListCursors, [nil, "page-2", nil])
    }

    @MainActor
    private func loadedViewModel(
        repository: MockStorePostRepository,
        postIds: [String],
        nextCursor: String? = nil
    ) async throws -> StorePostViewModel {
        let preference = Preference(name: "TH1765-store-post-refresh")
        preference.storeId = "boss-store-1"
        let viewModel = StorePostViewModel(dependency: .init(
            storePostRepository: repository,
            preference: preference,
            logManager: MockLogManager()
        ))
        repository.fetchPostListResult = .success(try makeResponse(postIds: postIds, nextCursor: nextCursor))
        var didLoad = false
        viewModel.output.isRefreshing
            .dropFirst()
            .sink { _ in didLoad = true }
            .store(in: &cancellables)

        viewModel.input.firstLoad.send(())

        try await waitUntil(timeout: 5) { didLoad }
        return viewModel
    }

    private func makeResponse(postIds: [String], nextCursor: String? = nil) throws -> StorePostListApiResponse {
        let fixture = try JSONSerialization.jsonObject(with: FixtureLoader.data("StorePostListResponse"))
        var response = try XCTUnwrap(fixture as? [String: Any])
        let template = try XCTUnwrap((response["contents"] as? [[String: Any]])?.first)
        response["contents"] = postIds.map { template.merging(["postId": $0]) { _, new in new } }
        response["cursor"] = ["hasMore": nextCursor != nil, "nextCursor": nextCursor ?? NSNull()] as [String: Any]
        return try JSONDecoder().decode(
            StorePostListApiResponse.self,
            from: JSONSerialization.data(withJSONObject: response)
        )
    }

    private func postIds(_ viewModel: StorePostViewModel) -> [String] {
        viewModel.output.postCellViewModelList.value.map(\.output.storePost.postId)
    }
}
