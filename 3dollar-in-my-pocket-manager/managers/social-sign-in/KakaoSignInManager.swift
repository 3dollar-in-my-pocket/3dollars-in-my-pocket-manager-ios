import RxSwift
import KakaoSDKUser
import KakaoSDKCommon

protocol KakaoSignInManagerProtocol {
    func signIn() -> Observable<String>
}

final class KakaoSignInManager: KakaoSignInManagerProtocol {
    static let shared = KakaoSignInManager()

    func signIn() -> Observable<String> {
        return .create { observer in
            if (KakaoSDKUser.UserApi.isKakaoTalkLoginAvailable()) {
                self.signInWithKakaoTalk(observer: observer)
            } else {
                self.signInWithKakaoAccount(observer: observer)
            }
            
            return Disposables.create()
        }
    }

    private func signInWithKakaoTalk(observer: AnyObserver<String>) {
        KakaoSDKUser.UserApi.shared.loginWithKakaoTalk {(oauthToken, error) in
            if let sdkError = error as? SdkError {
                if sdkError.isClientFailed {
                    switch sdkError.getClientError().reason {
                    case .Cancelled:
                        break
                        
                    default:
                        let errorMessage = sdkError.getApiError().info?.msg ?? ""
                        let error = BaseError.custom(errorMessage)
                        
                        observer.onError(error)
                    }
                }
            }
            else {
                if let accessToken = oauthToken?.accessToken {
                    observer.onNext(accessToken)
                    observer.onCompleted()
                } else {
                    let error = BaseError.custom("토큰이 비었습니다.")
                    
                    observer.onError(error)
                }
            }
        }
    }

    private func signInWithKakaoAccount(observer: AnyObserver<String>) {
        KakaoSDKUser.UserApi.shared.loginWithKakaoAccount {(oauthToken, error) in
            if let error = error {
                if let sdkError = error as? SdkError {
                    if sdkError.isClientFailed {
                        switch sdkError.getClientError().reason {
                        case .Cancelled:
                            break
                            
                        default:
                            let errorMessage = sdkError.getApiError().info?.msg ?? ""
                            let error = BaseError.custom(errorMessage)
                            
                            observer.onError(error)
                        }
                    }
                }
            }
            else {
                if let accessToken = oauthToken?.accessToken {
                    observer.onNext(accessToken)
                    observer.onCompleted()
                } else {
                    let error = BaseError.custom("토큰이 비었습니다.")
                    
                    observer.onError(error)
                }
            }
        }
    }
}
