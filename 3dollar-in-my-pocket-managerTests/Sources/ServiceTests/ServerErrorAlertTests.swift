import UIKit
import XCTest

@testable import _dollar_in_my_pocket_manager

final class ServerErrorAlertTests: XCTestCase {
    func test_TH1762_TC1_JSON이아닌에러응답이면_일시적인오류문구를보여준다() {
        XCTAssertEqual(alertMessage(for: ApiError.decodingError), Strings.httpErrorBadGateway)
    }

    func test_TH1762_TC2_본문이없는응답이면_일시적인오류문구를보여준다() {
        XCTAssertEqual(alertMessage(for: ApiError.emptyData), Strings.httpErrorBadGateway)
    }

    func test_TH1762_TC3_서버가JSON에러메시지를주면_그메시지를그대로보여준다() {
        let container = ApiErrorContainer(error: .unknown, message: "서버가 보낸 메시지")

        XCTAssertEqual(alertMessage(for: ApiError.errorContainer(container)), "서버가 보낸 메시지")
    }

    private func alertMessage(for error: Error) -> String? {
        let viewController = PresentationSpyViewController()

        viewController.showErrorAlert(error: error)

        return viewController.presentedAlert?.message
    }
}

private final class PresentationSpyViewController: BaseViewController {
    private(set) var presentedAlert: UIAlertController?

    override func present(
        _ viewControllerToPresent: UIViewController,
        animated flag: Bool,
        completion: (() -> Void)? = nil
    ) {
        presentedAlert = viewControllerToPresent as? UIAlertController
    }
}
