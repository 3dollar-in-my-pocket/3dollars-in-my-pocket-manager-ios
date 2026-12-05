import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class WaitingRegistrationViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    @MainActor
    func test_TH1678_TC36_승인되면_AI추천설정을저장하고승인알럿뒤메인으로간다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .success(try FixtureLoader.decode(BossWithSettingsResponse.self, from: "BossWithSettingsResponse"))
        let preference = makePreference()
        let viewModel = makeViewModel(repository: repository, preference: preference)
        let routes = record(viewModel)

        viewModel.input.startChecking.send(())

        try await waitUntil(timeout: 5) { routes.values == [.showApprovedAlert] }
        XCTAssertTrue(preference.enableAIRecommendation)

        viewModel.input.didConfirmApproved.send(())

        XCTAssertEqual(routes.values, [.showApprovedAlert, .goToMain])
    }

    @MainActor
    func test_TH1678_TC37_반려되면_반려알럿을띄우고확인하면토큰을지우고로그인으로간다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .failure(try apiError("ApiErrorContainerNotExistsSignupRegistration"))
        let preference = makePreference()
        preference.userToken = "token"
        let viewModel = makeViewModel(repository: repository, preference: preference)
        let routes = record(viewModel)

        viewModel.input.startChecking.send(())
        try await waitUntil(timeout: 5) { routes.values == [.showRejectedAlert] }
        viewModel.input.didConfirmRejected.send(.confirm)

        XCTAssertEqual(routes.values, [.showRejectedAlert, .goToSignin])
        XCTAssertEqual(preference.userToken, "")
    }

    @MainActor
    func test_TH1678_TC37_반려알럿에서문의하기를누르면_카카오채널을열고로그인으로간다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .failure(try apiError("ApiErrorContainerNotExistsSignupRegistration"))
        let preference = makePreference()
        preference.userToken = "token"
        let viewModel = makeViewModel(repository: repository, preference: preference)
        let routes = record(viewModel)

        viewModel.input.startChecking.send(())
        try await waitUntil(timeout: 5) { routes.values == [.showRejectedAlert] }
        viewModel.input.didConfirmRejected.send(.contact)

        XCTAssertEqual(routes.values, [.showRejectedAlert, .openKakaoChannel, .goToSignin])
        XCTAssertEqual(preference.userToken, "")
    }

    @MainActor
    func test_TH1678_TC38_대기중이거나네트워크오류면_화면을그대로두고주기마다다시확인한다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .failure(try apiError("ApiErrorContainerForbiddenWaitingApproveRegistration"))
        let viewModel = makeViewModel(repository: repository, pollingInterval: 0.1)
        let routes = record(viewModel)

        viewModel.input.startChecking.send(())
        try await waitUntil(timeout: 5) { repository.fetchUserCallCount >= 2 }
        repository.fetchUserResult = .failure(MockError.notStubbed())
        let countBeforeNetworkError = repository.fetchUserCallCount

        try await waitUntil(timeout: 5) { repository.fetchUserCallCount >= countBeforeNetworkError + 2 }
        XCTAssertEqual(routes.values, [])
        viewModel.input.stopChecking.send(())
    }

    @MainActor
    func test_TH1678_TC38_승인되는주기가오면_알럿을한번만띄우고확인을멈춘다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .failure(try apiError("ApiErrorContainerForbiddenWaitingApproveRegistration"))
        let viewModel = makeViewModel(repository: repository, pollingInterval: 0.1)
        let routes = record(viewModel)

        viewModel.input.startChecking.send(())
        try await waitUntil(timeout: 5) { repository.fetchUserCallCount >= 2 }
        repository.fetchUserResult = .success(try FixtureLoader.decode(BossWithSettingsResponse.self, from: "BossWithSettingsResponse"))

        try await waitUntil(timeout: 5) { routes.values == [.showApprovedAlert] }
        let countAfterApproval = repository.fetchUserCallCount
        try await Task.sleep(nanoseconds: 400_000_000)
        viewModel.input.startChecking.send(())
        try await Task.sleep(nanoseconds: 200_000_000)

        XCTAssertEqual(repository.fetchUserCallCount, countAfterApproval)
        XCTAssertEqual(routes.values, [.showApprovedAlert])
    }

    @MainActor
    func test_TH1678_TC39_화면을벗어나면확인을멈추고_다시들어오면바로확인한다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .failure(try apiError("ApiErrorContainerForbiddenWaitingApproveRegistration"))
        let viewModel = makeViewModel(repository: repository, pollingInterval: 0.2)

        viewModel.input.startChecking.send(())
        try await waitUntil(timeout: 5) { repository.fetchUserCallCount == 1 }
        viewModel.input.stopChecking.send(())
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(repository.fetchUserCallCount, 1)

        viewModel.input.startChecking.send(())

        try await waitUntil(timeout: 5) { repository.fetchUserCallCount == 2 }
        viewModel.input.stopChecking.send(())
    }

    @MainActor
    func test_TH1678_TC38_확인을연달아요청해도_요청이끝나기전에는한번만보낸다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .failure(try apiError("ApiErrorContainerForbiddenWaitingApproveRegistration"))
        repository.fetchUserDelayNanoseconds = 300_000_000
        let viewModel = makeViewModel(repository: repository)

        viewModel.input.startChecking.send(())
        viewModel.input.startChecking.send(())
        try await Task.sleep(nanoseconds: 100_000_000)

        XCTAssertEqual(repository.fetchUserCallCount, 1)
        viewModel.input.stopChecking.send(())
    }

    @MainActor
    func test_TH1678_TC39_확인요청중에멈추면_늦게온승인결과는무시하고다시들어오면바로확인한다() async throws {
        let repository = MockUserRepository()
        repository.fetchUserResult = .success(try FixtureLoader.decode(BossWithSettingsResponse.self, from: "BossWithSettingsResponse"))
        repository.fetchUserDelayNanoseconds = 300_000_000
        let viewModel = makeViewModel(repository: repository)
        let routes = record(viewModel)

        viewModel.input.startChecking.send(())
        try await waitUntil(timeout: 5) { repository.fetchUserCallCount == 1 }
        viewModel.input.stopChecking.send(())
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(routes.values, [])

        viewModel.input.startChecking.send(())

        try await waitUntil(timeout: 5) { routes.values == [.showApprovedAlert] }
        XCTAssertEqual(repository.fetchUserCallCount, 2)
    }

    func test_TH1678_TC40_로그아웃안내문구는_심사결과알림을받을수없다고알린다() {
        XCTAssertEqual(Strings.waitingLogoutNotice, "로그아웃하면 심사 결과 알림을 받을 수 없어요.")
    }

    func test_TH1678_TC41_개인정보처리방침주소는_새노션페이지다() {
        XCTAssertEqual(Bundle.privacyUrl, "https://massive-iguana-121.notion.site/3e97ad52990e807496f6d50d66b97c14")
    }

    func test_TH1678_TC42_영업설정문구는_바뀐안내로보인다() {
        XCTAssertEqual(Strings.Preference.RemoveLocationOnClose.title, "영업 종료 후에도 위치 표시")
        XCTAssertEqual(Strings.Preference.RemoveLocationOnClose.description, "영업이 끝나도 마지막 영업 위치가 손님들에게 표시돼요.")
        XCTAssertEqual(Strings.Preference.AutoOpenCloseControl.description, "설정한 영업시간에 맞춰 자동으로 영업을 시작하고 종료해요.\n※ 영업시간 설정이 필요해요.")
    }

    private final class RecordedRoutes {
        var values: [WaitingRegistrationViewModel.Route] = []
    }

    private func record(_ viewModel: WaitingRegistrationViewModel) -> RecordedRoutes {
        let routes = RecordedRoutes()
        viewModel.output.route
            .sink { routes.values.append($0) }
            .store(in: &cancellables)
        return routes
    }

    private func makePreference() -> Preference {
        Preference(name: "TH1678-waiting-registration")
    }

    private func makeViewModel(
        repository: MockUserRepository,
        preference: Preference? = nil,
        pollingInterval: TimeInterval = 30
    ) -> WaitingRegistrationViewModel {
        WaitingRegistrationViewModel(dependency: .init(
            userRepository: repository,
            preference: preference ?? makePreference(),
            pollingInterval: pollingInterval
        ))
    }

    private func apiError(_ fixture: String) throws -> ApiError {
        .errorContainer(try FixtureLoader.decode(ApiErrorContainer.self, from: fixture))
    }
}
