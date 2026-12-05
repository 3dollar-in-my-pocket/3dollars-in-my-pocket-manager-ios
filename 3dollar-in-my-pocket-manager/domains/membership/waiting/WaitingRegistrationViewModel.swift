import Foundation
import Combine

extension WaitingRegistrationViewModel {
    struct Input {
        let startChecking = PassthroughSubject<Void, Never>()
        let stopChecking = PassthroughSubject<Void, Never>()
        let didConfirmApproved = PassthroughSubject<Void, Never>()
        let didConfirmRejected = PassthroughSubject<RejectedAction, Never>()
    }

    struct Output {
        let route = PassthroughSubject<Route, Never>()
    }

    struct State {
        var isFetching = false
        var result: RegistrationResult?
    }

    enum RegistrationResult: Equatable {
        case approved
        case rejected
    }

    enum RejectedAction: Equatable {
        case confirm
        case contact
    }

    enum Route: Equatable {
        case showApprovedAlert
        case showRejectedAlert
        case goToMain
        case openKakaoChannel
        case goToSignin
    }

    struct Dependency {
        let userRepository: UserRepository
        let preference: Preference
        let pollingInterval: TimeInterval

        init(
            userRepository: UserRepository = UserRepositoryImpl(),
            preference: Preference = .shared,
            pollingInterval: TimeInterval = 30
        ) {
            self.userRepository = userRepository
            self.preference = preference
            self.pollingInterval = pollingInterval
        }
    }
}

final class WaitingRegistrationViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private var state = State()
    private let dependency: Dependency
    private var pollingCancellable: AnyCancellable?
    private var checkingGeneration = 0

    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency

        super.init()

        bind()
    }

    private func bind() {
        input.startChecking
            .withUnretained(self)
            .sink { (owner: WaitingRegistrationViewModel, _) in
                owner.startPolling()
            }
            .store(in: &cancellables)

        input.stopChecking
            .withUnretained(self)
            .sink { (owner: WaitingRegistrationViewModel, _) in
                owner.stopPolling()
            }
            .store(in: &cancellables)

        input.didConfirmApproved
            .map { Route.goToMain }
            .subscribe(output.route)
            .store(in: &cancellables)

        input.didConfirmRejected
            .withUnretained(self)
            .sink { (owner: WaitingRegistrationViewModel, action: RejectedAction) in
                owner.dependency.preference.clear()
                if action == .contact {
                    owner.output.route.send(.openKakaoChannel)
                }
                owner.output.route.send(.goToSignin)
            }
            .store(in: &cancellables)
    }

    private func startPolling() {
        guard state.result == nil else { return }

        checkRegistration()
        guard pollingCancellable == nil else { return }
        pollingCancellable = Timer.publish(every: dependency.pollingInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.checkRegistration()
            }
    }

    private func stopPolling() {
        pollingCancellable?.cancel()
        pollingCancellable = nil
        checkingGeneration += 1
        state.isFetching = false
    }

    private func checkRegistration() {
        Task { @MainActor [weak self] in
            await self?.fetchRegistration()
        }
    }

    @MainActor
    private func fetchRegistration() async {
        guard state.result == nil, !state.isFetching else { return }
        let generation = checkingGeneration
        state.isFetching = true
        let result = await dependency.userRepository.fetchUser()
        guard generation == checkingGeneration else { return }
        state.isFetching = false
        guard state.result == nil else { return }

        switch result {
        case .success(let response):
            dependency.preference.enableAIRecommendation = response.settings.enableSalesAIRecommendation
            finish(with: .approved)
        case .failure(let error):
            guard Self.isRejected(error) else { return }
            finish(with: .rejected)
        }
    }

    private func finish(with result: RegistrationResult) {
        state.result = result
        stopPolling()
        output.route.send(result == .approved ? .showApprovedAlert : .showRejectedAlert)
    }

    private static func isRejected(_ error: Error) -> Bool {
        guard let apiError = error as? ApiError,
              case .errorContainer(let container) = apiError else { return false }
        return container.error == .notExistsSignupRegistration
    }
}
