import Foundation
import Combine

extension StorePostCellViewModel {
    struct Input {
        let didTapEdit = PassthroughSubject<Void, Never>()
        let didTapDelete = PassthroughSubject<Void, Never>()
        let didTapLike = PassthroughSubject<Void, Never>()
    }

    struct Output {
        var storePost: StorePostApiResponse
        let isLiked: CurrentValueSubject<Bool, Never>
        let likeCount: CurrentValueSubject<Int, Never>
        let didTapEdit = PassthroughSubject<String, Never>()
        let didTapDelete = PassthroughSubject<String, Never>()
        let showErrorAlert = PassthroughSubject<Error, Never>()
    }

    struct State {
        var isUpdatingLike = false
    }

    struct Dependency {
        let storePostRepository: StorePostRepository
        let preference: Preference

        init(
            storePostRepository: StorePostRepository = StorePostRepositoryImpl(),
            preference: Preference = .shared
        ) {
            self.storePostRepository = storePostRepository
            self.preference = preference
        }
    }
}

final class StorePostCellViewModel {
    static let likeStickerId = "LIKE"

    let input = Input()
    var output: Output
    var cancellables = Set<AnyCancellable>()
    private var state = State()
    private let dependency: Dependency

    init(storePost: StorePostApiResponse, dependency: Dependency = Dependency()) {
        let likeSticker = storePost.stickers.first
        self.output = Output(
            storePost: storePost,
            isLiked: .init(likeSticker?.reactedByMe ?? false),
            likeCount: .init(likeSticker?.count ?? 0)
        )
        self.dependency = dependency

        bind()
    }

    private func bind() {
        input.didTapEdit
            .withUnretained(self)
            .map { (owner: StorePostCellViewModel, _) in
                owner.output.storePost.postId
            }
            .subscribe(output.didTapEdit)
            .store(in: &cancellables)

        input.didTapDelete
            .withUnretained(self)
            .map { (owner: StorePostCellViewModel, _) in
                owner.output.storePost.postId
            }
            .subscribe(output.didTapDelete)
            .store(in: &cancellables)

        input.didTapLike
            .withUnretained(self)
            .sink { (owner: StorePostCellViewModel, _) in
                Task { @MainActor in
                    await owner.toggleLike()
                }
            }
            .store(in: &cancellables)
    }

    @MainActor
    private func toggleLike() async {
        guard !state.isUpdatingLike else { return }
        state.isUpdatingLike = true
        defer { state.isUpdatingLike = false }

        let stickerId = output.storePost.stickers.first?.stickerId ?? Self.likeStickerId
        let willLike = !output.isLiked.value
        let input = StickersReplaceRequest(stickers: willLike ? [.init(stickerId: stickerId)] : [])
        let result = await dependency.storePostRepository.replaceNewsPostStickers(
            storeId: dependency.preference.storeId,
            postId: output.storePost.postId,
            input: input
        )

        switch result {
        case .success:
            applyLike(willLike, stickerId: stickerId)
        case .failure(let error):
            output.showErrorAlert.send(error)
        }
    }

    private func applyLike(_ isLiked: Bool, stickerId: String) {
        let likeCount = max(0, output.likeCount.value + (isLiked ? 1 : -1))

        if output.storePost.stickers.isEmpty {
            output.storePost.stickers = [
                StickerResponse(stickerId: stickerId, emoji: "", count: likeCount, reactedByMe: isLiked)
            ]
        } else {
            output.storePost.stickers[0].count = likeCount
            output.storePost.stickers[0].reactedByMe = isLiked
        }

        output.isLiked.send(isLiked)
        output.likeCount.send(likeCount)
    }
}
