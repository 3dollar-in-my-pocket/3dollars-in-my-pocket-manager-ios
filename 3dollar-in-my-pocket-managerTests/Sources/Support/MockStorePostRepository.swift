import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockStorePostRepository: StorePostRepository {
    var fetchPostListResult: ApiResult<StorePostListApiResponse> = .failure(MockError.notStubbed())
    var fetchPostListDelayNanoseconds: UInt64 = 0
    private(set) var fetchPostListCursors: [String?] = []
    var replaceNewsPostStickersResult: ApiResult<String> = .failure(MockError.notStubbed())
    var replaceNewsPostStickersDelayNanoseconds: UInt64 = 0

    struct ReplaceNewsPostStickersCall {
        let storeId: String
        let postId: String
        let stickerIds: [String]
    }

    private(set) var replaceNewsPostStickersCalls: [ReplaceNewsPostStickersCall] = []

    func fetchPostList(storeId: String, cursor: String?) async -> ApiResult<StorePostListApiResponse> {
        fetchPostListCursors.append(cursor)
        let result = fetchPostListResult
        if fetchPostListDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: fetchPostListDelayNanoseconds)
        }
        return result
    }

    func uploadPost(storeId: String, input: PostCreateApiRequest) async -> ApiResult<PostCreateApiResponse> {
        .failure(MockError.notStubbed())
    }

    func deletePost(storeId: String, postId: String) async -> ApiResult<String> {
        .failure(MockError.notStubbed())
    }

    func editPost(storeId: String, postId: String, input: PostCreateApiRequest) async -> ApiResult<StorePostApiResponse> {
        .failure(MockError.notStubbed())
    }

    func replaceNewsPostStickers(storeId: String, postId: String, input: StickersReplaceRequest) async -> ApiResult<String> {
        replaceNewsPostStickersCalls.append(.init(storeId: storeId, postId: postId, stickerIds: input.stickers.map(\.stickerId)))
        if replaceNewsPostStickersDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: replaceNewsPostStickersDelayNanoseconds)
        }
        return replaceNewsPostStickersResult
    }
}
