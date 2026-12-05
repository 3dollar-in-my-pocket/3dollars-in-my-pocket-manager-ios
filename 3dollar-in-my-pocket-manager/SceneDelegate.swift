import UIKit

import KakaoSDKAuth
import netfox

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    
    static var shared: SceneDelegate? {
        UIApplication.shared.connectedScenes.first?.delegate as? SceneDelegate
    }

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        #if DEBUG
        window = ShakeDetectingWindow(frame: windowScene.coordinateSpace.bounds)
        #else
        window = UIWindow(frame: windowScene.coordinateSpace.bounds)
        #endif
        window?.windowScene = windowScene
        window?.rootViewController = SplashViewController(viewModel: SplashViewModel())
        window?.makeKeyAndVisible()
        
        reserveDeepLinkIfExisted(connectionOptions: connectionOptions)
        reserveNotificationDeepLinkIfExisted(connectionOptions: connectionOptions)
    }
    
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        if let url = URLContexts.first?.url {
            if (KakaoSDKAuth.AuthApi.isKakaoTalkLoginUrl(url)) {
                _ = AuthController.handleOpenUrl(url: url)
            }
            DeepLinkHandler.shared.handle(url.absoluteString)
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
    }

    func sceneWillResignActive(_ scene: UIScene) {
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
    }

    func goToSignin() {
        self.window?.rootViewController = SigninViewController.instance()
        self.window?.makeKeyAndVisible()
    }
    
    func goToWaiting() {
        self.window?.rootViewController = WaitingViewController.instance()
        self.window?.makeKeyAndVisible()
    }

    func goToMain() {
        let mainTabViewController = MainTabController(viewModel: MainViewModel())
        let navigationController = UINavigationController(rootViewController: mainTabViewController)
        navigationController.isNavigationBarHidden = true
        self.window?.rootViewController = navigationController
        self.window?.makeKeyAndVisible()
    }
    
    private func reserveDeepLinkIfExisted(connectionOptions: UIScene.ConnectionOptions) {
        guard let url = connectionOptions.urlContexts.first?.url else { return }
        
        DeepLinkHandler.shared.handle(url.absoluteString)
    }
    
    private func reserveNotificationDeepLinkIfExisted(connectionOptions: UIScene.ConnectionOptions) {
        guard let userInfo = connectionOptions.notificationResponse?.notification.request.content.userInfo,
              let deepLink = userInfo["link"] as? String else { return }
        DeepLinkHandler.shared.handle(deepLink)
    }
}

extension SceneDelegate {
    final class ShakeDetectingWindow: UIWindow {
        override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if motion == .motionShake {
                let notificationFeedbackGenerator = UINotificationFeedbackGenerator()
                notificationFeedbackGenerator.prepare()
                notificationFeedbackGenerator.notificationOccurred(.success)
                NFX.sharedInstance().show()
            }
            super.motionEnded(motion, with: event)
        }
    }
}
