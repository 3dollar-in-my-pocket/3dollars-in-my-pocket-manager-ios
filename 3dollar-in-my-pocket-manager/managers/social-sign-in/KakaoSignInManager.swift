import RxSwift
import KakaoSDKUser
import KakaoSDKCommon

protocol KakaoSignInManagerProtocol {
    func signIn() -> Observable<String>
}

typealias KakaoLoginCompletion = (_ accessToken: String?, _ error: Error?) -> Void

protocol KakaoLoginClient {
    var isKakaoTalkLoginAvailable: Bool { get }

    func loginWithKakaoTalk(completion: @escaping KakaoLoginCompletion)
    func loginWithKakaoAccount(completion: @escaping KakaoLoginCompletion)
}

struct KakaoSDKLoginClient: KakaoLoginClient {
    var isKakaoTalkLoginAvailable: Bool {
        KakaoSDKUser.UserApi.isKakaoTalkLoginAvailable()
    }

    func loginWithKakaoTalk(completion: @escaping KakaoLoginCompletion) {
        KakaoSDKUser.UserApi.shared.loginWithKakaoTalk { oauthToken, error in
            completion(oauthToken?.accessToken, error)
        }
    }

    func loginWithKakaoAccount(completion: @escaping KakaoLoginCompletion) {
        KakaoSDKUser.UserApi.shared.loginWithKakaoAccount { oauthToken, error in
            completion(oauthToken?.accessToken, error)
        }
    }
}

enum KakaoSignInFailure: Equatable {
    case cancelled
    case failed(message: String)

    init(error: Error) {
        guard let sdkError = error as? SdkError else {
            self = .failed(message: Self.messageOrDefault(error.localizedDescription))
            return
        }

        switch sdkError {
        case .ClientFailed(reason: .Cancelled, _), .AuthFailed(reason: .AccessDenied, _):
            self = .cancelled
        case .ClientFailed(_, let message):
            self = .failed(message: Self.messageOrDefault(message))
        case .ApiFailed(_, let errorInfo):
            self = .failed(message: Self.messageOrDefault(errorInfo?.msg))
        case .AuthFailed(_, let errorInfo):
            self = .failed(message: Self.messageOrDefault(errorInfo?.errorDescription))
        case .AppsFailed(_, let errorInfo):
            self = .failed(message: Self.messageOrDefault(errorInfo?.errorMsg))
        }
    }

    private static func messageOrDefault(_ message: String?) -> String {
        guard let message, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return Strings.errorKakaoSignin
        }
        return message
    }
}

enum KakaoSignInOutcome: Equatable {
    case success(accessToken: String)
    case cancelled
    case failed(message: String)
}

final class KakaoSignInManager: KakaoSignInManagerProtocol {
    static let shared = KakaoSignInManager()

    private let client: KakaoLoginClient

    init(client: KakaoLoginClient = KakaoSDKLoginClient()) {
        self.client = client
    }

    func signIn() -> Observable<String> {
        return .create { observer in
            self.signIn { outcome in
                switch outcome {
                case .success(let accessToken):
                    observer.onNext(accessToken)
                    observer.onCompleted()
                case .cancelled:
                    observer.onCompleted()
                case .failed(let message):
                    observer.onError(BaseError.custom(message))
                }
            }

            return Disposables.create()
        }
    }

    func signIn(completion: @escaping (KakaoSignInOutcome) -> Void) {
        if client.isKakaoTalkLoginAvailable {
            Self.signInWithKakaoTalk(client: client, completion: completion)
        } else {
            Self.signInWithKakaoAccount(client: client, completion: completion)
        }
    }

    private static func signInWithKakaoTalk(
        client: KakaoLoginClient,
        completion: @escaping (KakaoSignInOutcome) -> Void
    ) {
        client.loginWithKakaoTalk { accessToken, error in
            guard let error else {
                completion(outcome(accessToken: accessToken))
                return
            }

            switch KakaoSignInFailure(error: error) {
            case .cancelled:
                completion(.cancelled)
            case .failed:
                signInWithKakaoAccount(client: client, completion: completion)
            }
        }
    }

    private static func signInWithKakaoAccount(
        client: KakaoLoginClient,
        completion: @escaping (KakaoSignInOutcome) -> Void
    ) {
        client.loginWithKakaoAccount { accessToken, error in
            guard let error else {
                completion(outcome(accessToken: accessToken))
                return
            }

            switch KakaoSignInFailure(error: error) {
            case .cancelled:
                completion(.cancelled)
            case .failed(let message):
                completion(.failed(message: message))
            }
        }
    }

    private static func outcome(accessToken: String?) -> KakaoSignInOutcome {
        guard let accessToken, !accessToken.isEmpty else {
            return .failed(message: Strings.errorKakaoSigninEmptyToken)
        }
        return .success(accessToken: accessToken)
    }
}
