import Combine
import Foundation
import Observation

extension SnsLinkSectionViewModel {
    struct Input {
        let onAppear = PassthroughSubject<Void, Never>()
        let didTapConnect = PassthroughSubject<SnsPlatform, Never>()
        let didTapDisconnect = PassthroughSubject<SnsLinkItem, Never>()
        let didConfirmDisconnect = PassthroughSubject<SnsLinkItem, Never>()
        let didReceiveAuthorizationCallback = PassthroughSubject<URL, Never>()
        let didCancelAuthorization = PassthroughSubject<Void, Never>()
        let didTapAddressInputToggle = PassthroughSubject<Void, Never>()
        let didTapOpenInstagramApp = PassthroughSubject<Void, Never>()
        let didTapProfessionalAccountInfo = PassthroughSubject<Void, Never>()
        let didTapPrecheckDontShowAgain = PassthroughSubject<Void, Never>()
        let didTapPrecheckShowGuide = PassthroughSubject<Void, Never>()
        let didTapProfessionalAccountConnect = PassthroughSubject<Void, Never>()
        let didDismissProfessionalAccountSheet = PassthroughSubject<Void, Never>()
    }

    struct Output {
        let route = PassthroughSubject<Route, Never>()
        let toast = PassthroughSubject<String, Never>()
        let addressInputVisibility = PassthroughSubject<Bool, Never>()
    }

    struct State {
        var items: [SnsLinkItem] = []
        var isLoaded = false
        var isAddressInputExpanded = false
        var isProcessing = false
        var isProfessionalAccountSheetPresented = false
        var professionalAccountSheetMode: SnsLinkProfessionalAccountSheetMode = .precheck
        var isPrecheckDontShowAgainChecked = false
    }

    enum Route {
        case openAuthorization(url: URL, callbackScheme: String)
        case presentDisconnectConfirm(SnsLinkItem)
        case openURL(URL, fallbackURL: URL?)
        case showErrorAlert(Error)
    }

    enum Constant {
        static let instagramAppURL = URL(string: "instagram://app")
        static let instagramProfessionalAccountHelpURL = URL(string: "https://help.instagram.com/502981923235522")
    }

    struct Config {
        let storeId: String
        let callbackScheme: String
        let hasSavedAddress: Bool

        init(storeId: String, callbackScheme: String, hasSavedAddress: Bool = false) {
            self.storeId = storeId
            self.callbackScheme = callbackScheme
            self.hasSavedAddress = hasSavedAddress
        }

        var returnUrl: String {
            "\(callbackScheme)://snsLink"
        }
    }

    struct Dependency {
        let snsLinkRepository: SnsLinkRepository
        let precheckStorage: SnsLinkPrecheckStorage

        init(
            snsLinkRepository: SnsLinkRepository = SnsLinkRepositoryImpl(),
            precheckStorage: SnsLinkPrecheckStorage = SnsLinkPrecheckUserDefaultsStorage()
        ) {
            self.snsLinkRepository = snsLinkRepository
            self.precheckStorage = precheckStorage
        }
    }
}

@Observable
final class SnsLinkSectionViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private(set) var state = State()
    private let config: Config
    private let dependency: Dependency
    private var authorizingPlatform: SnsPlatform?

    init(config: Config, dependency: Dependency = Dependency()) {
        self.config = config
        self.dependency = dependency

        super.init()

        bind()
    }

    var platformGroups: [SnsLinkPlatformGroup] {
        SnsPlatform.allCases.map { platform in
            SnsLinkPlatformGroup(platform: platform, items: state.items.filter { $0.platform == platform })
        }
    }

    var expiredPlatforms: [SnsPlatform] {
        SnsPlatform.allCases.filter { platform in
            state.items.contains { $0.platform == platform && $0.status == .expired }
        }
    }

    var isAddressInputToggleVisible: Bool {
        guard state.isLoaded else { return false }
        return state.items.isEmpty || config.hasSavedAddress || state.isAddressInputExpanded
    }

    var isAddressInputVisible: Bool {
        isAddressInputToggleVisible && state.isAddressInputExpanded
    }

    private func shouldShowPrecheck(platform: SnsPlatform) -> Bool {
        guard platform == .instagram else { return false }
        let hasInstagramLink = state.items.contains { $0.platform == .instagram }
        let storage = dependency.precheckStorage
        return hasInstagramLink.isNot && storage.isInstagramPrecheckHidden.isNot && storage.hasConnectedInstagram.isNot
    }

    private func bind() {
        input.onAppear
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task { await owner.fetchLinks() }
            }
            .store(in: &cancellables)

        input.didTapConnect
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, platform: SnsPlatform) in
                Task { await owner.handleConnectTap(platform: platform) }
            }
            .store(in: &cancellables)

        bindProfessionalAccountSheet()

        input.didTapDisconnect
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, item: SnsLinkItem) in
                owner.output.route.send(.presentDisconnectConfirm(item))
            }
            .store(in: &cancellables)

        input.didConfirmDisconnect
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, item: SnsLinkItem) in
                Task { await owner.disconnect(item: item) }
            }
            .store(in: &cancellables)

        input.didReceiveAuthorizationCallback
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, url: URL) in
                Task { await owner.handleAuthorizationCallback(url: url) }
            }
            .store(in: &cancellables)

        input.didCancelAuthorization
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task { await owner.cancelAuthorization() }
            }
            .store(in: &cancellables)

        input.didTapOpenInstagramApp
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                guard let appURL = Constant.instagramAppURL else { return }
                owner.output.route.send(.openURL(appURL, fallbackURL: Constant.instagramProfessionalAccountHelpURL))
            }
            .store(in: &cancellables)

        input.didTapAddressInputToggle
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task { await owner.toggleAddressInput() }
            }
            .store(in: &cancellables)
    }

    private func bindProfessionalAccountSheet() {
        input.didTapProfessionalAccountInfo
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task { await owner.presentProfessionalAccountSheet(mode: .guide) }
            }
            .store(in: &cancellables)

        input.didTapPrecheckShowGuide
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task { await owner.presentProfessionalAccountSheet(mode: .guide) }
            }
            .store(in: &cancellables)

        input.didTapPrecheckDontShowAgain
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task { await owner.togglePrecheckDontShowAgain() }
            }
            .store(in: &cancellables)

        input.didTapProfessionalAccountConnect
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task {
                    await owner.dismissProfessionalAccountSheet()
                    await owner.startAuthorization(platform: .instagram)
                }
            }
            .store(in: &cancellables)

        input.didDismissProfessionalAccountSheet
            .withUnretained(self)
            .sink { (owner: SnsLinkSectionViewModel, _) in
                Task { await owner.dismissProfessionalAccountSheet() }
            }
            .store(in: &cancellables)
    }

    @MainActor
    private func handleConnectTap(platform: SnsPlatform) async {
        guard state.isProcessing.isNot else { return }

        if shouldShowPrecheck(platform: platform) {
            presentProfessionalAccountSheet(mode: .precheck)
        } else {
            await startAuthorization(platform: platform)
        }
    }

    @MainActor
    private func presentProfessionalAccountSheet(mode: SnsLinkProfessionalAccountSheetMode) {
        if mode == .precheck {
            state.isPrecheckDontShowAgainChecked = dependency.precheckStorage.isInstagramPrecheckHidden
        }
        state.professionalAccountSheetMode = mode
        state.isProfessionalAccountSheetPresented = true
    }

    @MainActor
    private func dismissProfessionalAccountSheet() {
        state.isProfessionalAccountSheetPresented = false
    }

    @MainActor
    private func togglePrecheckDontShowAgain() {
        state.isPrecheckDontShowAgainChecked.toggle()
        dependency.precheckStorage.isInstagramPrecheckHidden = state.isPrecheckDontShowAgainChecked
    }

    @MainActor
    private func fetchLinks() async {
        let result = await dependency.snsLinkRepository.fetchSnsLinks(storeId: config.storeId)

        switch result {
        case .success(let response):
            state.items = response.contents.compactMap(SnsLinkItem.init(response:))
        case .failure:
            break
        }
        state.isLoaded = true
        output.addressInputVisibility.send(isAddressInputVisible)
    }

    @MainActor
    private func startAuthorization(platform: SnsPlatform) async {
        guard state.isProcessing.isNot else { return }
        state.isProcessing = true

        let result = await dependency.snsLinkRepository.startSnsLinkAuthorization(
            storeId: config.storeId,
            snsPlatform: platform.rawValue,
            input: SnsLinkAuthorizationRequest(returnUrl: config.returnUrl)
        )

        switch result {
        case .success(let response):
            guard let url = URL(string: response.authorizeUrl) else {
                state.isProcessing = false
                output.route.send(.showErrorAlert(ApiError.decodingError))
                return
            }
            authorizingPlatform = platform
            output.route.send(.openAuthorization(url: url, callbackScheme: config.callbackScheme))
        case .failure(let error):
            state.isProcessing = false
            output.route.send(.showErrorAlert(error))
        }
    }

    @MainActor
    private func handleAuthorizationCallback(url: URL) async {
        guard let platform = authorizingPlatform else { return }
        authorizingPlatform = nil

        switch SnsLinkCallbackResult(url: url) {
        case .authorized(let callbackPlatform, let request):
            guard callbackPlatform == nil || callbackPlatform == platform.rawValue else {
                state.isProcessing = false
                output.toast.send(Strings.SnsLink.Toast.failed)
                return
            }
            await connect(platform: platform, request: request)
        case .failed(let reason):
            state.isProcessing = false
            if platform == .instagram && reason == .failed {
                presentProfessionalAccountSheet(mode: .failed)
            } else {
                output.toast.send(reason.toastMessage)
            }
        }
    }

    @MainActor
    private func connect(platform: SnsPlatform, request: SnsLinkConnectRequest) async {
        let result = await dependency.snsLinkRepository.connectSnsLink(
            storeId: config.storeId,
            snsPlatform: platform.rawValue,
            input: request
        )
        state.isProcessing = false

        switch result {
        case .success(let response):
            if platform == .instagram {
                dependency.precheckStorage.hasConnectedInstagram = true
            }
            upsert(response)
        case .failure(let error):
            output.route.send(.showErrorAlert(error))
            await fetchLinks()
        }
    }

    @MainActor
    private func cancelAuthorization() async {
        authorizingPlatform = nil
        state.isProcessing = false
        await fetchLinks()
    }

    @MainActor
    private func disconnect(item: SnsLinkItem) async {
        guard state.isProcessing.isNot else { return }
        state.isProcessing = true

        let result = await dependency.snsLinkRepository.deleteSnsLink(storeId: config.storeId, snsLinkId: item.id)
        state.isProcessing = false

        switch result {
        case .success:
            state.items.removeAll { $0.id == item.id }
        case .failure(let error):
            output.route.send(.showErrorAlert(error))
        }
        await fetchLinks()
    }

    @MainActor
    private func toggleAddressInput() async {
        state.isAddressInputExpanded.toggle()
        output.addressInputVisibility.send(isAddressInputVisible)
    }

    @MainActor
    private func upsert(_ response: SnsLinkResponse) {
        guard let item = SnsLinkItem(response: response) else { return }

        if let index = state.items.firstIndex(where: { $0.id == item.id }) {
            state.items[index] = item
        } else {
            state.items.append(item)
        }
        output.addressInputVisibility.send(isAddressInputVisible)
    }
}

private extension SnsLinkFailureReason {
    var toastMessage: String {
        switch self {
        case .denied:
            return Strings.SnsLink.Toast.denied
        case .expiredRequest:
            return Strings.SnsLink.Toast.expiredRequest
        case .failed:
            return Strings.SnsLink.Toast.failed
        }
    }
}
