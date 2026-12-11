import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class MyPageMessageTabTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1676_TC5_메시지서브탭을누르면_메시지탭으로이동한다() {
        let viewModel = MyPageViewModel(dependency: .init(logManager: MockLogManager()))
        var selectedSubTabs: [MyPageSubTabType] = []
        viewModel.output.selectSubTab
            .sink { selectedSubTabs.append($0) }
            .store(in: &cancellables)

        viewModel.input.didTapSubTab.send(.message)

        XCTAssertEqual(selectedSubTabs, [.message])
        XCTAssertEqual(viewModel.output.pageViewControllerIndex.value, MyPageSubTabType.allCases.firstIndex(of: .message))
    }
}
