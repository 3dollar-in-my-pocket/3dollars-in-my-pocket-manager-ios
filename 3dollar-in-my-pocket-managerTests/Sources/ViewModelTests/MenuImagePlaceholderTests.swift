import UIKit
import XCTest

@testable import _dollar_in_my_pocket_manager

final class MenuImagePlaceholderTests: XCTestCase {
    func test_TH1728_TC4_사진없는메뉴는_빈메뉴이미지를보여준다() {
        let placeholder = Assets.imgEmptyMenu.image
        let imageView = UIImageView()

        imageView.setImage(BossStoreImage(imageUrl: nil), placeholder: placeholder)
        XCTAssertTrue(imageView.image === placeholder)

        imageView.image = nil
        imageView.setImage(nil, placeholder: placeholder)
        XCTAssertTrue(imageView.image === placeholder)
    }

    func test_TH1728_TC4_재사용된셀에서도이전메뉴사진대신_빈메뉴이미지를보여준다() {
        let placeholder = Assets.imgEmptyMenu.image
        let previousPhoto = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
            UIColor.gray.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
        let imageView = UIImageView()

        imageView.setImage(BossStoreImage(image: previousPhoto), placeholder: placeholder)
        XCTAssertTrue(imageView.image === previousPhoto)

        imageView.setImage(BossStoreImage(imageUrl: nil), placeholder: placeholder)
        XCTAssertTrue(imageView.image === placeholder)
    }
}
