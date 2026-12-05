import UIKit
import MessageUI

import CombineCocoa
import ReactorKit

final class WaitingViewController: BaseViewController, View, WaitingCoordinator {
    private let waitingView = WaitingView()
    private let waitingReactor = WaitingReactor(logManager: LogManager.shared)
    private let registrationViewModel: WaitingRegistrationViewModel
    private weak var coordinator: WaitingCoordinator?
    override var screenName: ScreenName {
        return .waiting
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    init(registrationViewModel: WaitingRegistrationViewModel = WaitingRegistrationViewModel()) {
        self.registrationViewModel = registrationViewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    static func instance() -> WaitingViewController {
        return WaitingViewController()
    }
    
    override func loadView() {
        self.view = self.waitingView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.coordinator = self
        self.reactor = self.waitingReactor
        bindRegistration()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        registrationViewModel.input.startChecking.send(())
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        registrationViewModel.input.stopChecking.send(())
    }
    
    override func bindEvent() {
        self.waitingReactor.goToKakaoChannelPublisher
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { _ in
                guard let url = URL(string: Bundle.kakaoChannelUrl) else { return }
                
                UIApplication.shared.open(url)
            })
            .disposed(by: self.eventDisposeBag)
        
        self.waitingReactor.goToSigninPublisher
            .asDriver(onErrorJustReturn: ())
            .drive(onNext: { [weak self] in
                self?.coordinator?.goToSignin()
            })
            .disposed(by: self.eventDisposeBag)
        
        self.waitingReactor.showLoadginPublisher
            .asDriver(onErrorJustReturn: false)
            .drive(onNext: { [weak self] isShow in
                self?.coordinator?.showLoading(isShow: isShow)
            })
            .disposed(by: self.eventDisposeBag)
        
        self.waitingReactor.showErrorAlert
            .asDriver(onErrorJustReturn: BaseError.unknown)
            .drive(onNext: { [weak self] error in
                self?.coordinator?.showErrorAlert(error: error)
            })
            .disposed(by: self.eventDisposeBag)
    }
    
    func bind(reactor: WaitingReactor) {
        self.waitingView.questionButton.rx.tap
            .map { Reactor.Action.tapQuestionButton }
            .bind(to: reactor.action)
            .disposed(by: self.disposeBag)
        
        self.waitingView.logoutButton.rx.tap
            .throttle(.milliseconds(500), scheduler: MainScheduler.instance)
            .map { Reactor.Action.tapLogout }
            .bind(to: reactor.action)
            .disposed(by: self.disposeBag)
    }
}

extension WaitingViewController {
    private func bindRegistration() {
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .mapVoid
            .subscribe(registrationViewModel.input.startChecking)
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .mapVoid
            .subscribe(registrationViewModel.input.stopChecking)
            .store(in: &cancellables)
        
        waitingView.logoutButton.tapPublisher
            .subscribe(registrationViewModel.input.stopChecking)
            .store(in: &cancellables)
        
        registrationViewModel.output.route
            .main
            .withUnretained(self)
            .sink { (owner: WaitingViewController, route: WaitingRegistrationViewModel.Route) in
                owner.handleRegistrationRoute(route)
            }
            .store(in: &cancellables)
    }
    
    private func handleRegistrationRoute(_ route: WaitingRegistrationViewModel.Route) {
        switch route {
        case .showApprovedAlert:
            showApprovedAlert()
        case .showRejectedAlert:
            showRejectedAlert()
        case .goToMain:
            goToMain()
        case .openKakaoChannel:
            guard let url = URL(string: Bundle.kakaoChannelUrl) else { return }
            UIApplication.shared.open(url)
        case .goToSignin:
            coordinator?.goToSignin()
        }
    }
    
    private func showApprovedAlert() {
        let alert = UIAlertController(
            title: Strings.waitingApprovedTitle,
            message: Strings.waitingApprovedMessage,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: Strings.commonOk, style: .default) { [weak self] _ in
            self?.registrationViewModel.input.didConfirmApproved.send(())
        })
        presentReplacingCurrent(alert)
    }
    
    private func showRejectedAlert() {
        let alert = UIAlertController(
            title: Strings.waitingRejectedTitle,
            message: Strings.waitingRejectedMessage,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: Strings.commonOk, style: .cancel) { [weak self] _ in
            self?.registrationViewModel.input.didConfirmRejected.send(.confirm)
        })
        alert.addAction(UIAlertAction(title: Strings.waitingQuestionButton, style: .default) { [weak self] _ in
            self?.registrationViewModel.input.didConfirmRejected.send(.contact)
        })
        presentReplacingCurrent(alert)
    }
    
    private func presentReplacingCurrent(_ alert: UIAlertController) {
        guard let presentedViewController else {
            present(alert, animated: true)
            return
        }
        presentedViewController.dismiss(animated: false) { [weak self] in
            self?.present(alert, animated: true)
        }
    }
    
    private func goToMain() {
        SceneDelegate.shared?.goToMain()
    }
}

extension WaitingViewController: MFMailComposeViewControllerDelegate {
    func mailComposeController(
        _ controller: MFMailComposeViewController,
        didFinishWith result: MFMailComposeResult,
        error: Error?
    ) {
        controller.dismiss(animated: true, completion: nil)
    }
}
