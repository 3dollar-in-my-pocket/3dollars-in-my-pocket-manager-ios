import UIKit

@testable import _dollar_in_my_pocket_manager

final class MockImageRepository: ImageRepository {
    var uploadImagesResult: ApiResult<[BossStoreImage]> = .failure(MockError.notStubbed())
    private(set) var uploadedImages: [[UIImage]] = []

    func uploadImages(images: [UIImage], fileType: FileType, imageType: ImageType) async -> ApiResult<[BossStoreImage]> {
        uploadedImages.append(images)
        return uploadImagesResult
    }
}
