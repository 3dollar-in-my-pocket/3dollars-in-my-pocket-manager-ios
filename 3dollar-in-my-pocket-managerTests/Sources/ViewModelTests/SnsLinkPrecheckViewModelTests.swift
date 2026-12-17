import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

@MainActor
final class SnsLinkPrecheckViewModelTests: XCTestCase {
    private var repository: MockSnsLinkRepository!
    private var precheckStorage: MockSnsLinkPrecheckStorage!
    private var cancellables: Set<AnyCancellable>!
    private var routes: [SnsLinkSectionViewModel.Route]!

    override func setUp() {
        super.setUp()
        repository = MockSnsLinkRepository()
        precheckStorage = MockSnsLinkPrecheckStorage()
        cancellables = []
        routes = []
    }

    override func tearDown() {
        repository = nil
        precheckStorage = nil
        cancellables = nil
        routes = nil
        super.tearDown()
    }

    func test_TH1653_TC13_미연결인스타의연결하기를누르면_연동시작없이연결전확인시트를띄운다() async throws {
        let viewModel = try await loadedViewModel()

        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        XCTAssertEqual(viewModel.state.professionalAccountSheetMode, .precheck)
        XCTAssertFalse(viewModel.state.isPrecheckDontShowAgainChecked)
        try await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertTrue(repository.startAuthorizationCalls.isEmpty)
        XCTAssertTrue(routes.isEmpty)
    }

    func test_TH1653_TC13_쓰레드의연결하기를누르면_확인시트없이바로연동을시작한다() async throws {
        let viewModel = try await loadedViewModel()

        viewModel.input.didTapConnect.send(.threads)
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertFalse(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertEqual(repository.startAuthorizationCalls.map(\.snsPlatform), ["THREADS"])
    }

    func test_TH1653_TC14_확인시트에서프로페셔널계정이에요를누르면_시트를닫고인스타연동을시작한다() async throws {
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        viewModel.input.didTapProfessionalAccountConnect.send(())
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertFalse(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertEqual(repository.startAuthorizationCalls.map(\.snsPlatform), ["INSTAGRAM"])
        guard case .openAuthorization = routes.first else {
            return XCTFail("openAuthorization route expected, got \(String(describing: routes.first))")
        }
    }

    func test_TH1653_TC15_확인시트에서아직이에요를누르면_같은시트가바꾸는방법으로바뀐다() async throws {
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        viewModel.input.didTapPrecheckShowGuide.send(())
        try await waitUntil { viewModel.state.professionalAccountSheetMode == .guide }

        XCTAssertTrue(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertTrue(repository.startAuthorizationCalls.isEmpty)
    }

    func test_TH1653_TC15_미연결인스타의정보아이콘을누르면_바꾸는방법시트를띄운다() async throws {
        let viewModel = try await loadedViewModel()

        viewModel.input.didTapProfessionalAccountInfo.send(())
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        XCTAssertEqual(viewModel.state.professionalAccountSheetMode, .guide)
        XCTAssertTrue(repository.startAuthorizationCalls.isEmpty)
    }

    func test_TH1653_TC16_다시보지않기를체크하면_기기에저장하고다음연결하기는바로연동을시작한다() async throws {
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        viewModel.input.didTapPrecheckDontShowAgain.send(())
        try await waitUntil { viewModel.state.isPrecheckDontShowAgainChecked }
        XCTAssertTrue(precheckStorage.isInstagramPrecheckHidden)

        viewModel.input.didDismissProfessionalAccountSheet.send(())
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented == false }
        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertFalse(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertEqual(repository.startAuthorizationCalls.map(\.snsPlatform), ["INSTAGRAM"])
    }

    func test_TH1653_TC16_다시보지않기를체크했다가풀면_기기저장값도풀린다() async throws {
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        viewModel.input.didTapPrecheckDontShowAgain.send(())
        try await waitUntil { viewModel.state.isPrecheckDontShowAgainChecked }
        viewModel.input.didTapPrecheckDontShowAgain.send(())
        try await waitUntil { viewModel.state.isPrecheckDontShowAgainChecked == false }

        XCTAssertFalse(precheckStorage.isInstagramPrecheckHidden)
    }

    func test_TH1653_TC17_인스타연결에성공하면_기기에저장하고다음부터확인시트를건너뛴다() async throws {
        repository.connectSnsLinkResult = .success(link(id: "i1", platform: "INSTAGRAM", status: "CONNECTED"))
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }
        viewModel.input.didTapProfessionalAccountConnect.send(())
        try await waitUntil { self.routes.isEmpty == false }

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=INSTAGRAM&state=s1&handoff=h1"))
        try await waitUntil { viewModel.state.items.isEmpty == false }

        XCTAssertTrue(precheckStorage.hasConnectedInstagram)
    }

    func test_TH1653_TC17_인스타연결에성공한적있는기기면_확인시트없이바로연동을시작한다() async throws {
        precheckStorage.hasConnectedInstagram = true
        let viewModel = try await loadedViewModel()

        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertFalse(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertEqual(repository.startAuthorizationCalls.map(\.snsPlatform), ["INSTAGRAM"])
    }

    func test_TH1653_TC17_만료된인스타를다시연결하면_확인시트없이바로연동을시작한다() async throws {
        let viewModel = try await loadedViewModel(links: [link(id: "i1", platform: "INSTAGRAM", status: "EXPIRED")])

        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertFalse(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertEqual(repository.startAuthorizationCalls.map(\.snsPlatform), ["INSTAGRAM"])
    }

    func test_TH1653_TC17_쓰레드연결에성공하면_인스타확인시트저장값은그대로다() async throws {
        repository.connectSnsLinkResult = .success(link(id: "t1", platform: "THREADS", status: "CONNECTED"))
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapConnect.send(.threads)
        try await waitUntil { self.routes.isEmpty == false }

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=THREADS&state=s1&handoff=h1"))
        try await waitUntil { viewModel.state.items.isEmpty == false }

        XCTAssertFalse(precheckStorage.hasConnectedInstagram)
    }

    func test_TH1653_TC18_바꾸는방법시트에서다시연결하기를누르면_확인시트없이바로연동을시작한다() async throws {
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapProfessionalAccountInfo.send(())
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        viewModel.input.didTapProfessionalAccountConnect.send(())
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertFalse(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertEqual(repository.startAuthorizationCalls.map(\.snsPlatform), ["INSTAGRAM"])
    }

    func test_TH1653_TC18_연결실패시트에서다시연결하기를누르면_확인시트없이바로연동을시작한다() async throws {
        let viewModel = try await loadedViewModel()
        viewModel.input.didTapConnect.send(.instagram)
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }
        viewModel.input.didTapProfessionalAccountConnect.send(())
        try await waitUntil { self.routes.isEmpty == false }
        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=INSTAGRAM&result=FAILED"))
        try await waitUntil { viewModel.state.professionalAccountSheetMode == .failed }
        routes.removeAll()

        viewModel.input.didTapProfessionalAccountConnect.send(())
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertFalse(viewModel.state.isProfessionalAccountSheetPresented)
        XCTAssertEqual(repository.startAuthorizationCalls.map(\.snsPlatform), ["INSTAGRAM", "INSTAGRAM"])
    }

    private func loadedViewModel(links: [SnsLinkResponse] = []) async throws -> SnsLinkSectionViewModel {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: links))]
        repository.startSnsLinkAuthorizationResult = .success(SnsLinkAuthorizationResponse(authorizeUrl: "https://example.com/authorize"))
        let viewModel = SnsLinkSectionViewModel(
            config: .init(storeId: "store-1", callbackScheme: "dollars-manager-dev"),
            dependency: .init(snsLinkRepository: repository, precheckStorage: precheckStorage)
        )
        viewModel.output.route
            .sink { [weak self] in self?.routes.append($0) }
            .store(in: &cancellables)
        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }
        return viewModel
    }

    private func callbackURL(_ query: String) throws -> URL {
        try XCTUnwrap(URL(string: "dollars-manager-dev://snsLink?\(query)"))
    }

    private func link(id: String, platform: String, status: String) -> SnsLinkResponse {
        SnsLinkResponse(snsLinkId: id, snsPlatform: platform, status: status, username: "user_\(id)", connectedAt: "2026-12-13T14:05:00")
    }
}
