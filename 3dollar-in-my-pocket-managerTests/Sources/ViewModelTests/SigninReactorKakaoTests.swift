import XCTest

import KakaoSDKCommon
// swiftlint:disable:next no_rx_reactorkit - 레거시 ReactorKit 화면(SigninReactor)의 Rx 출력을 구독해 검증한다
import RxSwift

@testable import _dollar_in_my_pocket_manager

final class SigninReactorKakaoTests: XCTestCase {
    private final class UnusedAppleSignInManager: AppleSignInManagerProtocol {
        func signIn() -> Observable<SignInResult> {
            .error(MockError.notStubbed())
        }
    }

    private final class UnusedAuthService: AuthServiceType {
        private(set) var loginCallCount = 0

        func login(socialType: SocialType, token: String) -> Observable<LoginResponse> {
            loginCallCount += 1
            return .error(MockError.notStubbed())
        }

        // swiftlint:disable:next function_parameter_count - AuthServiceType 시그니처를 그대로 따른다
        func signup(
            ownerName: String,
            storeName: String,
            registerationNumber: String,
            categories: [StoreCategory],
            photoUrl: String,
            socialType: SocialType,
            token: String
        ) -> Observable<LoginResponse> {
            .error(MockError.notStubbed())
        }

        func signout() -> Observable<String> {
            .error(MockError.notStubbed())
        }

        func fetchMyInfo() -> Observable<BossWithSettingsResponse> {
            .error(MockError.notStubbed())
        }

        func signinDemo(code: String) -> Observable<LoginResponse> {
            .error(MockError.notStubbed())
        }
    }

    private let disposeBag = DisposeBag()

    private func makeReactor(kakaoClient: MockKakaoLoginClient, authService: UnusedAuthService) -> SigninReactor {
        SigninReactor(
            kakaoManager: KakaoSignInManager(client: kakaoClient),
            appleSignInManager: UnusedAppleSignInManager(),
            authService: authService,
            logManager: .shared
        )
    }

    func test_TH1701_TC6_카카오로그인이실패하면_에러알럿을발행한다() {
        let kakaoClient = MockKakaoLoginClient(isKakaoTalkLoginAvailable: false)
        let errorInfo = ErrorInfo(code: .Internal, msg: "카카오 서버 오류", requiredScopes: nil)
        kakaoClient.kakaoAccountResult = .failure(SdkError.ApiFailed(reason: .Internal, errorInfo: errorInfo))
        let authService = UnusedAuthService()
        let reactor = makeReactor(kakaoClient: kakaoClient, authService: authService)
        var alertMessages: [String] = []
        reactor.showErrorAlert
            .subscribe(onNext: { alertMessages.append($0.localizedDescription) })
            .disposed(by: disposeBag)
        _ = reactor.state

        reactor.action.onNext(.tapSignInButton(socialType: .kakao))

        XCTAssertEqual(alertMessages, ["카카오 서버 오류"])
        XCTAssertEqual(authService.loginCallCount, 0)
    }

    func test_TH1701_TC6_카카오로그인을취소하면_에러알럿없이_로그인요청도하지않는다() {
        let kakaoClient = MockKakaoLoginClient(isKakaoTalkLoginAvailable: true)
        kakaoClient.kakaoTalkResult = .failure(SdkError(reason: .Cancelled))
        let authService = UnusedAuthService()
        let reactor = makeReactor(kakaoClient: kakaoClient, authService: authService)
        var alertCount = 0
        reactor.showErrorAlert
            .subscribe(onNext: { _ in alertCount += 1 })
            .disposed(by: disposeBag)
        _ = reactor.state

        reactor.action.onNext(.tapSignInButton(socialType: .kakao))

        XCTAssertEqual(alertCount, 0)
        XCTAssertEqual(authService.loginCallCount, 0)
    }
}
