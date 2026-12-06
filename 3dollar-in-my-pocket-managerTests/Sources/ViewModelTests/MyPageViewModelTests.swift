import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class MyPageViewModelTests: XCTestCase {
    private let preferenceSuiteName = "MyPageViewModelTests"
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        UserDefaults().removePersistentDomain(forName: preferenceSuiteName)
        super.tearDown()
    }

    func test_TH1697_TC4_딥링크로하위탭을고르면_해당페이지가선택되고탭클릭로그는보내지않는다() {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        var selectedSubTabs: [MyPageSubTabType] = []
        viewModel.output.selectSubTab
            .sink { selectedSubTabs.append($0) }
            .store(in: &cancellables)

        viewModel.input.selectSubTabFromDeepLink.send(.message)

        XCTAssertEqual(viewModel.output.pageViewControllerIndex.value, MyPageSubTabType.allCases.firstIndex(of: .message))
        XCTAssertEqual(selectedSubTabs, [.message])
        XCTAssertTrue(logManager.sentEvents.isEmpty)
    }

    func test_TH1697_TC4_딥링크로쿠폰탭을고르면_쿠폰툴팁을닫고본것으로저장한다() {
        let preference = Preference(name: preferenceSuiteName)
        let viewModel = makeViewModel(preference: preference)
        var couponTooltipStates: [Bool] = []
        viewModel.output.showCouponTooltip
            .sink { couponTooltipStates.append($0) }
            .store(in: &cancellables)

        viewModel.input.selectSubTabFromDeepLink.send(.coupon)

        XCTAssertEqual(viewModel.output.pageViewControllerIndex.value, MyPageSubTabType.allCases.firstIndex(of: .coupon))
        XCTAssertEqual(couponTooltipStates, [false])
        XCTAssertTrue(preference.shownMyPageCouponTooltip)
    }

    func test_TH1697_TC4_사용자가하위탭을누르면_기존처럼탭클릭로그를보낸다() {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)

        viewModel.input.didTapSubTab.send(.statistics)

        XCTAssertEqual(viewModel.output.pageViewControllerIndex.value, MyPageSubTabType.allCases.firstIndex(of: .statistics))
        XCTAssertEqual(logManager.sentEvents.count, 1)
    }

    private func makeViewModel(
        logManager: MockLogManager = MockLogManager(),
        preference: Preference? = nil
    ) -> MyPageViewModel {
        let dependency = MyPageViewModel.Dependency(
            logManager: logManager,
            preference: preference ?? Preference(name: preferenceSuiteName)
        )
        return MyPageViewModel(dependency: dependency)
    }
}
