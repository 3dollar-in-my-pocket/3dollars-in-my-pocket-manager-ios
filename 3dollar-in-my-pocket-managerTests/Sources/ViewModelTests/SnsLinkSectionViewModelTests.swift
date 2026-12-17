import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

@MainActor
final class SnsLinkSectionViewModelTests: XCTestCase {
    private var repository: MockSnsLinkRepository!
    private var precheckStorage: MockSnsLinkPrecheckStorage!
    private var cancellables: Set<AnyCancellable>!
    private var routes: [SnsLinkSectionViewModel.Route]!
    private var toasts: [String]!
    private var addressInputVisibilities: [Bool]!

    override func setUp() {
        super.setUp()
        repository = MockSnsLinkRepository()
        precheckStorage = MockSnsLinkPrecheckStorage()
        cancellables = []
        routes = []
        toasts = []
        addressInputVisibilities = []
    }

    override func tearDown() {
        repository = nil
        precheckStorage = nil
        cancellables = nil
        routes = nil
        toasts = nil
        addressInputVisibilities = nil
        super.tearDown()
    }

    func test_TH1653_TC1_연결이없으면_두플랫폼모두미연결이고주소입력토글이보인다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: []))]
        let viewModel = makeViewModel()

        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }

        XCTAssertEqual(viewModel.platformGroups.map(\.platform), [.threads, .instagram])
        XCTAssertTrue(viewModel.platformGroups.allSatisfy { $0.items.isEmpty })
        XCTAssertTrue(viewModel.isAddressInputToggleVisible)
        XCTAssertFalse(viewModel.isAddressInputVisible)
        XCTAssertTrue(viewModel.expiredPlatforms.isEmpty)
    }

    func test_TH1653_TC2_목록을플랫폼별로묶고_만료된플랫폼을배너대상으로돌려준다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: [
            link(id: "t1", platform: "THREADS", status: "CONNECTED"),
            link(id: "i1", platform: "INSTAGRAM", status: "EXPIRED"),
            link(id: "x1", platform: "TIKTOK", status: "CONNECTED")
        ]))]
        let viewModel = makeViewModel()

        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }

        XCTAssertEqual(viewModel.platformGroups.map { $0.items.map(\.id) }, [["t1"], ["i1"]])
        XCTAssertEqual(viewModel.expiredPlatforms, [.instagram])
        XCTAssertFalse(viewModel.isAddressInputToggleVisible)
        XCTAssertEqual(addressInputVisibilities.last, false)
    }

    func test_TH1653_TC3_연결하기를누르면_앱스킴returnUrl로연동을시작하고authorizeUrl을그대로연다() async throws {
        let authorizeUrl = "https://threads.com/oauth/authorize?client_id=1&redirect_uri=https%3A%2F%2Fapi.example.com%2Fcallback&state=eyJ.abc"
        repository.startSnsLinkAuthorizationResult = .success(SnsLinkAuthorizationResponse(authorizeUrl: authorizeUrl))
        let viewModel = makeViewModel()

        viewModel.input.didTapConnect.send(.threads)
        try await waitUntil { self.routes.isEmpty == false }

        XCTAssertEqual(
            repository.startAuthorizationCalls,
            [.init(storeId: "store-1", snsPlatform: "THREADS", returnUrl: "dollars-manager-dev://snsLink")]
        )
        guard case .openAuthorization(let url, let callbackScheme) = routes.first else {
            return XCTFail("openAuthorization route expected, got \(String(describing: routes.first))")
        }
        XCTAssertEqual(url.absoluteString, authorizeUrl)
        XCTAssertEqual(callbackScheme, "dollars-manager-dev")
    }

    func test_TH1653_TC4_성공콜백이오면_state와handoff로연결API를한번호출하고목록에추가한다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: []))]
        repository.connectSnsLinkResult = .success(link(id: "new", platform: "INSTAGRAM", status: "CONNECTED"))
        let viewModel = try await makeAuthorizingViewModel(platform: .instagram)

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=INSTAGRAM&state=s%2B1&handoff=h1"))
        try await waitUntil { viewModel.state.items.isEmpty == false }

        XCTAssertEqual(
            repository.connectCalls,
            [.init(storeId: "store-1", snsPlatform: "INSTAGRAM", input: SnsLinkConnectRequest(state: "s+1", handoff: "h1"))]
        )
        XCTAssertEqual(viewModel.state.items.map(\.id), ["new"])
        XCTAssertFalse(viewModel.state.isProcessing)
    }

    func test_TH1653_TC4_같은콜백이두번와도_연결API는한번만호출한다() async throws {
        repository.connectSnsLinkResult = .success(link(id: "new", platform: "THREADS", status: "CONNECTED"))
        let viewModel = try await makeAuthorizingViewModel(platform: .threads)
        let url = try callbackURL("snsPlatform=THREADS&state=s1&handoff=h1")

        viewModel.input.didReceiveAuthorizationCallback.send(url)
        viewModel.input.didReceiveAuthorizationCallback.send(url)
        try await waitUntil { viewModel.state.items.isEmpty == false }

        XCTAssertEqual(repository.connectCalls.count, 1)
    }

    func test_TH1653_TC5_만료된계정을다시연결하면_같은snsLinkId항목이연결됨으로바뀐다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: [
            link(id: "t1", platform: "THREADS", status: "EXPIRED")
        ]))]
        repository.connectSnsLinkResult = .success(link(id: "t1", platform: "THREADS", status: "CONNECTED"))
        let viewModel = makeViewModel()
        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }
        try await startAuthorization(viewModel, platform: .threads)

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=THREADS&state=s1&handoff=h1"))
        try await waitUntil { self.repository.connectCalls.isEmpty == false && viewModel.state.isProcessing == false }

        XCTAssertEqual(viewModel.state.items.map(\.id), ["t1"])
        XCTAssertEqual(viewModel.state.items.first?.status, .connected)
        XCTAssertTrue(viewModel.expiredPlatforms.isEmpty)
    }

    func test_TH1653_TC6_취소결과가오면_연결API없이취소토스트를보인다() async throws {
        let viewModel = try await makeAuthorizingViewModel(platform: .instagram)

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=INSTAGRAM&result=DENIED"))
        try await waitUntil { self.toasts.isEmpty == false }

        XCTAssertEqual(toasts, [Strings.SnsLink.Toast.denied])
        XCTAssertTrue(repository.connectCalls.isEmpty)
        XCTAssertFalse(viewModel.state.isProcessing)
    }

    func test_TH1653_TC6_요청만료결과가오면_다시시도안내토스트를보인다() async throws {
        let viewModel = try await makeAuthorizingViewModel(platform: .threads)

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=THREADS&result=EXPIRED_REQUEST"))
        try await waitUntil { self.toasts.isEmpty == false }

        XCTAssertEqual(toasts, [Strings.SnsLink.Toast.expiredRequest])
        XCTAssertTrue(repository.connectCalls.isEmpty)
    }

    func test_TH1653_TC7_연결API가실패하면_에러알럿을띄우고목록을다시조회한다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: []))]
        repository.connectSnsLinkResult = .failure(MockError.notStubbed("invalid_sns_link_state"))
        let viewModel = try await makeAuthorizingViewModel(platform: .threads)
        routes.removeAll()

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=THREADS&state=s1&handoff=h1"))
        try await waitUntil { self.repository.fetchSnsLinksCallCount == 1 }

        guard case .showErrorAlert = routes.first else {
            return XCTFail("showErrorAlert route expected, got \(String(describing: routes.first))")
        }
        XCTAssertEqual(repository.connectCalls.count, 1)
        XCTAssertFalse(viewModel.state.isProcessing)
    }

    func test_TH1653_TC8_브라우저를닫으면_연결없이목록을다시조회한다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: []))]
        let viewModel = try await makeAuthorizingViewModel(platform: .threads)

        viewModel.input.didCancelAuthorization.send(())
        try await waitUntil { self.repository.fetchSnsLinksCallCount == 1 }

        XCTAssertTrue(repository.connectCalls.isEmpty)
        XCTAssertFalse(viewModel.state.isProcessing)

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=THREADS&state=s1&handoff=h1"))
        try await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertTrue(repository.connectCalls.isEmpty)
    }

    func test_TH1653_TC9_해제를누르면_확인을묻고확인하면해제후목록을다시조회한다() async throws {
        repository.fetchSnsLinksResults = [
            .success(SnsLinkListResponse(contents: [link(id: "t1", platform: "THREADS", status: "EXPIRED")])),
            .success(SnsLinkListResponse(contents: []))
        ]
        repository.deleteSnsLinkResult = .success("OK")
        let viewModel = makeViewModel()
        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }
        let item = try XCTUnwrap(viewModel.state.items.first)

        viewModel.input.didTapDisconnect.send(item)
        guard case .presentDisconnectConfirm(let confirmItem) = routes.last else {
            return XCTFail("presentDisconnectConfirm route expected")
        }
        XCTAssertEqual(confirmItem, item)
        XCTAssertTrue(repository.deleteCalls.isEmpty)

        viewModel.input.didConfirmDisconnect.send(item)
        try await waitUntil { viewModel.state.items.isEmpty }

        XCTAssertEqual(repository.deleteCalls, [.init(storeId: "store-1", snsLinkId: "t1")])
        XCTAssertEqual(repository.fetchSnsLinksCallCount, 2)
    }

    func test_TH1653_TC9_해제API가실패하면_에러알럿을띄우고목록을다시조회한다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: [link(id: "t1", platform: "THREADS", status: "CONNECTED")]))]
        repository.deleteSnsLinkResult = .failure(MockError.notStubbed("not_found_sns_link"))
        let viewModel = makeViewModel()
        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }
        let item = try XCTUnwrap(viewModel.state.items.first)

        viewModel.input.didConfirmDisconnect.send(item)
        try await waitUntil { self.repository.fetchSnsLinksCallCount == 2 }

        XCTAssertTrue(routes.contains { if case .showErrorAlert = $0 { return true } else { return false } })
    }

    func test_TH1653_TC10_연결이없을때토글을누르면_주소입력칸이보이고다시누르면숨는다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: []))]
        let viewModel = makeViewModel()
        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }

        viewModel.input.didTapAddressInputToggle.send(())
        try await waitUntil { viewModel.isAddressInputVisible }
        viewModel.input.didTapAddressInputToggle.send(())
        try await waitUntil { viewModel.isAddressInputVisible == false }

        XCTAssertEqual(addressInputVisibilities, [false, true, false])
    }

    func test_TH1653_TC10_주소칸을편뒤계정을연결해도_주소칸은그대로보인다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: []))]
        repository.connectSnsLinkResult = .success(link(id: "new", platform: "THREADS", status: "CONNECTED"))
        let viewModel = makeViewModel()
        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }
        viewModel.input.didTapAddressInputToggle.send(())
        try await waitUntil { viewModel.isAddressInputVisible }
        try await startAuthorization(viewModel, platform: .threads)

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=THREADS&state=s1&handoff=h1"))
        try await waitUntil { viewModel.state.items.isEmpty == false }

        XCTAssertTrue(viewModel.isAddressInputToggleVisible)
        XCTAssertEqual(addressInputVisibilities.last, true)
    }

    func test_TH1653_TC10_저장된주소가있으면_연결이있어도주소입력토글이보인다() async throws {
        repository.fetchSnsLinksResults = [.success(SnsLinkListResponse(contents: [link(id: "t1", platform: "THREADS", status: "CONNECTED")]))]
        let viewModel = makeViewModel(hasSavedAddress: true)

        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }

        XCTAssertTrue(viewModel.isAddressInputToggleVisible)
        XCTAssertFalse(viewModel.isAddressInputVisible)
    }

    func test_TH1653_TC12_목록조회가실패하면_알럿없이주소입력토글을보인다() async throws {
        repository.fetchSnsLinksResults = [.failure(MockError.notStubbed("network"))]
        let viewModel = makeViewModel()

        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }

        XCTAssertTrue(routes.isEmpty)
        XCTAssertTrue(viewModel.isAddressInputToggleVisible)
        XCTAssertTrue(viewModel.platformGroups.allSatisfy { $0.items.isEmpty })
    }

    func test_TH1653_TC3_연동시작API가실패하면_에러알럿을띄우고다시누를수있다() async throws {
        repository.startSnsLinkAuthorizationResult = .failure(MockError.notStubbed("not_allowed_sns_link_return_url"))
        let viewModel = makeViewModel()

        viewModel.input.didTapConnect.send(.threads)
        try await waitUntil { self.routes.isEmpty == false }

        guard case .showErrorAlert = routes.first else {
            return XCTFail("showErrorAlert route expected, got \(String(describing: routes.first))")
        }
        XCTAssertFalse(viewModel.state.isProcessing)
    }

    func test_TH1653_TC3_연결하기를연달아누르면_연동시작은한번만호출한다() async throws {
        repository.startSnsLinkAuthorizationResult = .success(SnsLinkAuthorizationResponse(authorizeUrl: "https://example.com/authorize"))
        let viewModel = makeViewModel()

        viewModel.input.didTapConnect.send(.threads)
        viewModel.input.didTapConnect.send(.threads)
        try await waitUntil { self.routes.isEmpty == false }
        try await Task.sleep(nanoseconds: 50_000_000)

        XCTAssertEqual(repository.startAuthorizationCalls.count, 1)
    }

    func test_TH1653_TC6_콜백플랫폼이시작한플랫폼과다르면_연결하지않고실패토스트를보인다() async throws {
        let viewModel = try await makeAuthorizingViewModel(platform: .threads)

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=INSTAGRAM&state=s1&handoff=h1"))
        try await waitUntil { self.toasts.isEmpty == false }

        XCTAssertEqual(toasts, [Strings.SnsLink.Toast.failed])
        XCTAssertTrue(repository.connectCalls.isEmpty)
        XCTAssertFalse(viewModel.state.isProcessing)
    }

    func test_TH1653_TC9_해제후목록재조회가실패해도_해제한항목은화면에서빠진다() async throws {
        repository.fetchSnsLinksResults = [
            .success(SnsLinkListResponse(contents: [link(id: "t1", platform: "THREADS", status: "CONNECTED")])),
            .failure(MockError.notStubbed("network"))
        ]
        repository.deleteSnsLinkResult = .success("OK")
        let viewModel = makeViewModel()
        viewModel.input.onAppear.send(())
        try await waitUntil { viewModel.state.isLoaded }
        let item = try XCTUnwrap(viewModel.state.items.first)

        viewModel.input.didConfirmDisconnect.send(item)
        try await waitUntil { self.repository.fetchSnsLinksCallCount == 2 }

        XCTAssertTrue(viewModel.state.items.isEmpty)
    }

    func test_TH1653_TC11_인스타연동결과가FAILED면_토스트대신연결실패시트를띄운다() async throws {
        let viewModel = try await makeAuthorizingViewModel(platform: .instagram)
        routes.removeAll()

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=INSTAGRAM&result=FAILED"))
        try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }

        XCTAssertEqual(viewModel.state.professionalAccountSheetMode, .failed)
        XCTAssertTrue(routes.isEmpty)
        XCTAssertTrue(toasts.isEmpty)
        XCTAssertTrue(repository.connectCalls.isEmpty)
        XCTAssertFalse(viewModel.state.isProcessing)
    }

    func test_TH1653_TC11_쓰레드연동결과가FAILED면_시트없이실패토스트를보인다() async throws {
        let viewModel = try await makeAuthorizingViewModel(platform: .threads)
        routes.removeAll()

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=THREADS&result=FAILED"))
        try await waitUntil { self.toasts.isEmpty == false }

        XCTAssertEqual(toasts, [Strings.SnsLink.Toast.failed])
        XCTAssertTrue(routes.isEmpty)
    }

    func test_TH1653_TC11_인스타취소결과면_시트없이취소토스트를보인다() async throws {
        let viewModel = try await makeAuthorizingViewModel(platform: .instagram)
        routes.removeAll()

        viewModel.input.didReceiveAuthorizationCallback.send(try callbackURL("snsPlatform=INSTAGRAM&result=DENIED"))
        try await waitUntil { self.toasts.isEmpty == false }

        XCTAssertTrue(routes.isEmpty)
        XCTAssertEqual(toasts, [Strings.SnsLink.Toast.denied])
    }

    func test_TH1653_TC11_인스타그램앱에서바꾸기를누르면_앱URL과도움말URL로연다() {
        let viewModel = makeViewModel()

        viewModel.input.didTapOpenInstagramApp.send(())

        guard case .openURL(let url, let fallbackURL) = routes.first else {
            return XCTFail("openURL route expected, got \(String(describing: routes.first))")
        }
        XCTAssertEqual(url.absoluteString, "instagram://app")
        XCTAssertEqual(fallbackURL?.absoluteString, "https://help.instagram.com/502981923235522")
    }

    private func makeViewModel(hasSavedAddress: Bool = false) -> SnsLinkSectionViewModel {
        let viewModel = SnsLinkSectionViewModel(
            config: .init(storeId: "store-1", callbackScheme: "dollars-manager-dev", hasSavedAddress: hasSavedAddress),
            dependency: .init(snsLinkRepository: repository, precheckStorage: precheckStorage)
        )
        viewModel.output.route
            .sink { [weak self] in self?.routes.append($0) }
            .store(in: &cancellables)
        viewModel.output.toast
            .sink { [weak self] in self?.toasts.append($0) }
            .store(in: &cancellables)
        viewModel.output.addressInputVisibility
            .sink { [weak self] in self?.addressInputVisibilities.append($0) }
            .store(in: &cancellables)
        return viewModel
    }

    private func makeAuthorizingViewModel(platform: SnsPlatform) async throws -> SnsLinkSectionViewModel {
        let viewModel = makeViewModel()
        try await startAuthorization(viewModel, platform: platform)
        return viewModel
    }

    private func startAuthorization(_ viewModel: SnsLinkSectionViewModel, platform: SnsPlatform) async throws {
        repository.startSnsLinkAuthorizationResult = .success(SnsLinkAuthorizationResponse(authorizeUrl: "https://example.com/authorize"))
        let routeCount = routes.count
        viewModel.input.didTapConnect.send(platform)
        if platform == .instagram {
            try await waitUntil { viewModel.state.isProfessionalAccountSheetPresented }
            viewModel.input.didTapProfessionalAccountConnect.send(())
        }
        try await waitUntil { self.routes.count > routeCount }
    }

    private func callbackURL(_ query: String) throws -> URL {
        try XCTUnwrap(URL(string: "dollars-manager-dev://snsLink?\(query)"))
    }

    private func link(id: String, platform: String, status: String) -> SnsLinkResponse {
        SnsLinkResponse(snsLinkId: id, snsPlatform: platform, status: status, username: "user_\(id)", connectedAt: "2026-12-13T14:05:00")
    }
}
