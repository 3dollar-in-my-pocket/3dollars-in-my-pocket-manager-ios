import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class StorePostLikeViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1678_TC32_좋아요를누르면_LIKE를보내고빨간하트와개수가1늘어난다() async throws {
        let repository = MockStorePostRepository()
        repository.replaceNewsPostStickersResult = .success("OK")
        let cellViewModel = try await loadCellViewModels(repository: repository)[0]

        cellViewModel.input.didTapLike.send(())

        try await waitUntil(timeout: 5) { cellViewModel.output.isLiked.value }
        XCTAssertEqual(cellViewModel.output.likeCount.value, 3)
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.map(\.stickerIds), [["LIKE"]])
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.first?.storeId, "boss-store-1")
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.first?.postId, "news-post-1")
        XCTAssertEqual(cellViewModel.output.storePost.stickers.first?.reactedByMe, true)
        XCTAssertEqual(cellViewModel.output.storePost.stickers.first?.count, 3)
    }

    @MainActor
    func test_TH1678_TC32_좋아요를다시누르면_빈스티커를보내고개수가되돌아간다() async throws {
        let repository = MockStorePostRepository()
        repository.replaceNewsPostStickersResult = .success("OK")
        let cellViewModel = try await loadCellViewModels(repository: repository)[0]

        cellViewModel.input.didTapLike.send(())
        try await waitUntil(timeout: 5) { cellViewModel.output.isLiked.value }
        cellViewModel.input.didTapLike.send(())

        try await waitUntil(timeout: 5) { !cellViewModel.output.isLiked.value }
        XCTAssertEqual(cellViewModel.output.likeCount.value, 2)
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.map(\.stickerIds), [["LIKE"], []])
    }

    @MainActor
    func test_TH1678_TC33_스티커가없는소식은_좋아요0으로시작하고누르면LIKE로1이된다() async throws {
        let repository = MockStorePostRepository()
        repository.replaceNewsPostStickersResult = .success("OK")
        let cellViewModel = try await loadCellViewModels(repository: repository)[1]
        XCTAssertFalse(cellViewModel.output.isLiked.value)
        XCTAssertEqual(cellViewModel.output.likeCount.value, 0)

        cellViewModel.input.didTapLike.send(())

        try await waitUntil(timeout: 5) { cellViewModel.output.isLiked.value }
        XCTAssertEqual(cellViewModel.output.likeCount.value, 1)
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.map(\.stickerIds), [["LIKE"]])
        XCTAssertEqual(cellViewModel.output.storePost.stickers.map(\.stickerId), ["LIKE"])
    }

    @MainActor
    func test_TH1678_TC34_좋아요가실패하면_에러알럿을띄우고상태를유지한다() async throws {
        let repository = MockStorePostRepository()
        repository.replaceNewsPostStickersResult = .failure(MockError.notStubbed())
        let viewModel = makeViewModel(repository: repository)
        var didShowError = false
        viewModel.output.route
            .sink { route in
                if case .showErrorAlert = route {
                    didShowError = true
                }
            }
            .store(in: &cancellables)
        let cellViewModel = try await loadCellViewModels(viewModel: viewModel, repository: repository)[0]

        cellViewModel.input.didTapLike.send(())

        try await waitUntil(timeout: 5) { didShowError }
        XCTAssertFalse(cellViewModel.output.isLiked.value)
        XCTAssertEqual(cellViewModel.output.likeCount.value, 2)
        XCTAssertEqual(cellViewModel.output.storePost.stickers.first?.count, 2)
        XCTAssertEqual(cellViewModel.output.storePost.stickers.first?.reactedByMe, false)
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.count, 1)
    }

    @MainActor
    func test_TH1678_TC34_실패요청중연타는한번만보내고_실패뒤에는다시보낼수있다() async throws {
        let repository = MockStorePostRepository()
        repository.replaceNewsPostStickersResult = .failure(MockError.notStubbed())
        repository.replaceNewsPostStickersDelayNanoseconds = 300_000_000
        let cellViewModel = try await loadCellViewModels(repository: repository)[0]

        cellViewModel.input.didTapLike.send(())
        cellViewModel.input.didTapLike.send(())
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.count, 1)

        repository.replaceNewsPostStickersResult = .success("OK")
        repository.replaceNewsPostStickersDelayNanoseconds = 0
        cellViewModel.input.didTapLike.send(())

        try await waitUntil(timeout: 5) { cellViewModel.output.isLiked.value }
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.count, 2)
        XCTAssertEqual(cellViewModel.output.likeCount.value, 3)
    }

    @MainActor
    func test_TH1678_TC32_소식을수정하면_수정응답의좋아요상태로하트와개수를맞춘다() async throws {
        let repository = MockStorePostRepository()
        repository.replaceNewsPostStickersResult = .success("OK")
        let viewModel = makeViewModel(repository: repository)
        var uploadViewModel: UploadPostViewModel?
        viewModel.output.route
            .sink { route in
                if case .pushEdit(let editViewModel) = route {
                    uploadViewModel = editViewModel
                }
            }
            .store(in: &cancellables)
        let cellViewModel = try await loadCellViewModels(viewModel: viewModel, repository: repository)[0]
        var editedPost = cellViewModel.output.storePost
        editedPost.body = "수정한 소식"
        editedPost.stickers[0].count = 7
        editedPost.stickers[0].reactedByMe = true

        cellViewModel.input.didTapEdit.send(())
        try await waitUntil(timeout: 5) { uploadViewModel != nil }
        uploadViewModel?.output.onEditedPost.send(editedPost)

        try await waitUntil(timeout: 5) { cellViewModel.output.likeCount.value == 7 }
        XCTAssertTrue(cellViewModel.output.isLiked.value)
        XCTAssertEqual(cellViewModel.output.storePost.body, "수정한 소식")

        cellViewModel.input.didTapLike.send(())

        try await waitUntil(timeout: 5) { !cellViewModel.output.isLiked.value }
        XCTAssertEqual(cellViewModel.output.likeCount.value, 6)
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.map(\.stickerIds), [[]])
    }

    @MainActor
    func test_TH1678_TC34_요청중에다시누르면_요청을한번만보낸다() async throws {
        let repository = MockStorePostRepository()
        repository.replaceNewsPostStickersResult = .success("OK")
        repository.replaceNewsPostStickersDelayNanoseconds = 300_000_000
        let cellViewModel = try await loadCellViewModels(repository: repository)[0]

        cellViewModel.input.didTapLike.send(())
        cellViewModel.input.didTapLike.send(())

        try await waitUntil(timeout: 5) { cellViewModel.output.isLiked.value }
        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertEqual(repository.replaceNewsPostStickersCalls.count, 1)
        XCTAssertEqual(cellViewModel.output.likeCount.value, 3)
    }

    private func makeViewModel(repository: MockStorePostRepository) -> StorePostViewModel {
        let preference = Preference(name: "TH1678-store-post-like")
        preference.storeId = "boss-store-1"
        return StorePostViewModel(dependency: .init(
            storePostRepository: repository,
            preference: preference,
            logManager: MockLogManager()
        ))
    }

    @MainActor
    private func loadCellViewModels(
        viewModel: StorePostViewModel? = nil,
        repository: MockStorePostRepository
    ) async throws -> [StorePostCellViewModel] {
        repository.fetchPostListResult = .success(try FixtureLoader.decode(StorePostListApiResponse.self, from: "StorePostListResponse"))
        let viewModel = viewModel ?? makeViewModel(repository: repository)
        retainedViewModels.append(viewModel)

        viewModel.input.firstLoad.send(())

        try await waitUntil(timeout: 5) { viewModel.output.postCellViewModelList.value.count == 2 }
        return viewModel.output.postCellViewModelList.value
    }

    private var retainedViewModels: [StorePostViewModel] = []
}
