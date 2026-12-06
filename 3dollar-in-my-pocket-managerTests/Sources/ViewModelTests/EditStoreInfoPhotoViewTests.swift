import Combine
import UIKit
import XCTest

@testable import _dollar_in_my_pocket_manager

final class EditStoreInfoPhotoViewTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    func test_TH1678_TC20_사진추가칸은움직일수없고그앞으로놓으면첫사진자리로간다() {
        let photoView = makePhotoView()

        XCTAssertFalse(photoView.collectionView(photoView.collectionView, canMoveItemAt: IndexPath(item: 0, section: 0)))
        XCTAssertTrue(photoView.collectionView(photoView.collectionView, canMoveItemAt: IndexPath(item: 1, section: 0)))
        XCTAssertEqual(photoView.targetIndexPathForMove(proposedIndexPath: IndexPath(item: 0, section: 0)), IndexPath(item: 1, section: 0))
        XCTAssertEqual(photoView.targetIndexPathForMove(proposedIndexPath: IndexPath(item: 2, section: 0)), IndexPath(item: 2, section: 0))
    }

    func test_TH1678_TC20_셀을옮기면_사진기준인덱스로이동이벤트를보낸다() {
        let photoView = makePhotoView()
        var moves: [EditStoreInfoViewModel.PhotoMove] = []
        photoView.didMovePhoto.sink { moves.append($0) }.store(in: &cancellables)

        photoView.collectionView(
            photoView.collectionView,
            moveItemAt: IndexPath(item: 3, section: 0),
            to: IndexPath(item: 1, section: 0)
        )

        XCTAssertEqual(moves, [.init(sourceIndex: 2, destinationIndex: 0)])
    }

    private func makePhotoView() -> EditStoreInfoPhotoView {
        let photoView = EditStoreInfoPhotoView()
        photoView.bind(images: [
            BossStoreImage(imageUrl: "https://example.com/1.png"),
            BossStoreImage(imageUrl: "https://example.com/2.png"),
            BossStoreImage(imageUrl: "https://example.com/3.png")
        ])
        return photoView
    }
}
