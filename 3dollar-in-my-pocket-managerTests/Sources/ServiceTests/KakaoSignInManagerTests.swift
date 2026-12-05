import XCTest

import KakaoSDKCommon

@testable import _dollar_in_my_pocket_manager

final class KakaoSignInManagerTests: XCTestCase {
    private func signInOutcomes(client: MockKakaoLoginClient) -> [KakaoSignInOutcome] {
        var outcomes: [KakaoSignInOutcome] = []
        KakaoSignInManager(client: client).signIn { outcomes.append($0) }
        return outcomes
    }

    func test_TH1701_TC1_카카오톡이없으면_계정로그인으로_토큰을발행한다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: false)
        client.kakaoAccountResult = .success("account-token")

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(client.kakaoTalkCallCount, 0)
        XCTAssertEqual(outcomes, [.success(accessToken: "account-token")])
    }

    func test_TH1701_TC2_카카오톡로그인이취소외이유로실패하면_계정로그인으로넘어가_토큰을발행한다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: true)
        client.kakaoTalkResult = .failure(SdkError(reason: .NotSupported))
        client.kakaoAccountResult = .success("account-token")

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(client.kakaoTalkCallCount, 1)
        XCTAssertEqual(client.kakaoAccountCallCount, 1)
        XCTAssertEqual(outcomes, [.success(accessToken: "account-token")])
    }

    func test_TH1701_TC2_카카오톡로그인이API에러로실패해도_계정로그인으로넘어간다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: true)
        client.kakaoTalkResult = .failure(SdkError.ApiFailed(reason: .Internal, errorInfo: nil))
        client.kakaoAccountResult = .success("account-token")

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(client.kakaoAccountCallCount, 1)
        XCTAssertEqual(outcomes, [.success(accessToken: "account-token")])
    }

    func test_TH1701_TC3_카카오톡로그인을취소하면_계정로그인없이_에러없이끝난다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: true)
        client.kakaoTalkResult = .failure(SdkError(reason: .Cancelled))

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(client.kakaoAccountCallCount, 0)
        XCTAssertEqual(outcomes, [.cancelled])
    }

    func test_TH1701_TC3_계정로그인을취소하면_에러없이끝난다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: false)
        client.kakaoAccountResult = .failure(SdkError(reason: .Cancelled))

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(outcomes, [.cancelled])
    }

    func test_TH1701_TC3_동의화면에서취소하면_계정로그인도_카카오톡로그인도_에러없이끝난다() {
        let accountClient = MockKakaoLoginClient(isKakaoTalkLoginAvailable: false)
        accountClient.kakaoAccountResult = .failure(SdkError.AuthFailed(reason: .AccessDenied, errorInfo: nil))
        let talkClient = MockKakaoLoginClient(isKakaoTalkLoginAvailable: true)
        talkClient.kakaoTalkResult = .failure(SdkError.AuthFailed(reason: .AccessDenied, errorInfo: nil))

        let accountOutcomes = signInOutcomes(client: accountClient)
        let talkOutcomes = signInOutcomes(client: talkClient)

        XCTAssertEqual(accountOutcomes, [.cancelled])
        XCTAssertEqual(talkOutcomes, [.cancelled])
        XCTAssertEqual(talkClient.kakaoAccountCallCount, 0)
    }

    func test_TH1701_TC4_계정로그인이API에러로실패하면_서버메시지로에러를발행한다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: false)
        let errorInfo = ErrorInfo(code: .Internal, msg: "카카오 서버 오류", requiredScopes: nil)
        client.kakaoAccountResult = .failure(SdkError.ApiFailed(reason: .Internal, errorInfo: errorInfo))

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(outcomes, [.failed(message: "카카오 서버 오류")])
    }

    func test_TH1701_TC4_카카오톡과계정로그인이모두실패하면_계정로그인에러를발행한다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: true)
        client.kakaoTalkResult = .failure(SdkError(reason: .Unknown))
        client.kakaoAccountResult = .failure(SdkError(reason: .IllegalState, message: "illegal state."))

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(outcomes, [.failed(message: "illegal state.")])
    }

    func test_TH1701_TC4_SdkError가아닌에러도_에러를발행한다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: false)
        client.kakaoAccountResult = .failure(BaseError.custom("network down"))

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(outcomes, [.failed(message: "network down")])
    }

    func test_TH1701_TC4_토큰없이성공하면_빈토큰에러를발행한다() {
        let client = MockKakaoLoginClient(isKakaoTalkLoginAvailable: false)
        client.kakaoAccountResult = MockKakaoLoginClient.LoginResult(accessToken: nil, error: nil)

        let outcomes = signInOutcomes(client: client)

        XCTAssertEqual(outcomes, [.failed(message: Strings.errorKakaoSigninEmptyToken)])
    }

    func test_TH1701_TC5_클라이언트에러는_클라이언트에러메시지를쓴다() {
        let failure = KakaoSignInFailure(error: SdkError(reason: .BadParameter, message: "bad parameters."))

        XCTAssertEqual(failure, .failed(message: "bad parameters."))
    }

    func test_TH1701_TC5_에러메시지가비면_기본문구를쓴다() {
        let emptyClientMessage = KakaoSignInFailure(error: SdkError.ClientFailed(reason: .Unknown, errorMessage: " "))
        let missingApiInfo = KakaoSignInFailure(error: SdkError.ApiFailed(reason: .Internal, errorInfo: nil))
        let missingAuthInfo = KakaoSignInFailure(error: SdkError.AuthFailed(reason: .InvalidGrant, errorInfo: nil))

        XCTAssertEqual(emptyClientMessage, .failed(message: Strings.errorKakaoSignin))
        XCTAssertEqual(missingApiInfo, .failed(message: Strings.errorKakaoSignin))
        XCTAssertEqual(missingAuthInfo, .failed(message: Strings.errorKakaoSignin))
    }

    func test_TH1701_TC5_취소는_실패가아니라_취소로분류한다() {
        let failure = KakaoSignInFailure(error: SdkError(reason: .Cancelled))

        XCTAssertEqual(failure, .cancelled)
    }
}
