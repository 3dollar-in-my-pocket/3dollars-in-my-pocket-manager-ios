import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockKakaoLoginClient: KakaoLoginClient {
    struct LoginResult {
        let accessToken: String?
        let error: Error?

        static func success(_ accessToken: String) -> LoginResult {
            LoginResult(accessToken: accessToken, error: nil)
        }

        static func failure(_ error: Error) -> LoginResult {
            LoginResult(accessToken: nil, error: error)
        }
    }

    var isKakaoTalkLoginAvailable: Bool
    var kakaoTalkResult: LoginResult = .failure(MockError.notStubbed("loginWithKakaoTalk"))
    var kakaoAccountResult: LoginResult = .failure(MockError.notStubbed("loginWithKakaoAccount"))
    private(set) var kakaoTalkCallCount = 0
    private(set) var kakaoAccountCallCount = 0

    init(isKakaoTalkLoginAvailable: Bool) {
        self.isKakaoTalkLoginAvailable = isKakaoTalkLoginAvailable
    }

    func loginWithKakaoTalk(completion: @escaping KakaoLoginCompletion) {
        kakaoTalkCallCount += 1
        completion(kakaoTalkResult.accessToken, kakaoTalkResult.error)
    }

    func loginWithKakaoAccount(completion: @escaping KakaoLoginCompletion) {
        kakaoAccountCallCount += 1
        completion(kakaoAccountResult.accessToken, kakaoAccountResult.error)
    }
}
