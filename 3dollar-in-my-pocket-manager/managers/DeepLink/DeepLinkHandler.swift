import UIKit
import OSLog

protocol DeepLinkHandlerProtocol: AnyObject {
    func handle(_ urlString: String)
    
    func handleReservedDeepLink()
}


final class DeepLinkHandler: DeepLinkHandlerProtocol {
    static let shared = DeepLinkHandler()
    
    private var mainTabController: MainTabController? {
        let rootViewController = SceneDelegate.shared?.window?.rootViewController
        let navigationViewController = rootViewController as? UINavigationController
        
        return navigationViewController?.topViewController as? MainTabController
    }
    
    private var canHandleDeepLink: Bool {
        mainTabController.isNotNil
    }
    
    private var reservedDeepLink: String?
    
    func handle(_ urlString: String) {
        guard canHandleDeepLink else {
            reservedDeepLink = urlString
            return
        }
        
        guard let destination = DeepLinkDestination(urlString: urlString, scheme: Bundle.deeplinkScheme) else {
            os_log(.debug, "🔴알 수 없는 형태의 딥링크입니다. %{PUBLIC}@", urlString)
            return
        }
        
        switch destination {
        case .reviewList:
            let viewModel = ReviewListViewModel()
            let viewController = ReviewListViewController(viewModel: viewModel)
            
            route(viewController)
        case .home:
            moveToTab(.home)
        case .storePreferences:
            moveToTab(.home) { homeNavigationController in
                homeNavigationController?.pushViewController(PreferenceViewController(), animated: true)
            }
        case .setting:
            moveToTab(.setting)
        case .store(let subTab):
            moveToTab(.myPage) { myPageNavigationController in
                let myPageViewController = myPageNavigationController?.viewControllers.first as? MyPageViewController
                myPageViewController?.select(subTab: subTab)
            }
        }
    }
    
    func handleReservedDeepLink() {
        guard let reservedDeepLink, canHandleDeepLink else { return }
        
        handle(reservedDeepLink)
        self.reservedDeepLink = nil
    }
    
    private func moveToTab(
        _ tab: TabBarTag,
        completion: ((UINavigationController?) -> Void)? = nil
    ) {
        guard let mainTabController else { return }
        
        let selectTab = {
            let selectedViewController = mainTabController.select(tab: tab)
            let navigationController = selectedViewController as? UINavigationController
            
            navigationController?.popToRootViewController(animated: false)
            completion?(navigationController)
        }
        
        if let presentingViewController = mainTabController.presentedViewController?.presentingViewController {
            presentingViewController.dismiss(animated: true, completion: selectTab)
        } else {
            selectTab()
        }
    }
    
    private func route(_ viewController: UIViewController) {
        guard let rootViewController = SceneDelegate.shared?.window?.rootViewController else { return }
        let topViewController = UIUtils.topViewController(base: rootViewController)
        
        if viewController is UINavigationController {
            topViewController?.present(viewController, animated: true)
        } else if let navigationController = topViewController?.navigationController {
            navigationController.pushViewController(viewController, animated: true)
        } else if let navigationController = topViewController as? UINavigationController {
            navigationController.pushViewController(viewController, animated: true)
        } else if let tabBarController = topViewController as? UITabBarController,
                  let navigationController = tabBarController.selectedViewController as? UINavigationController {
            navigationController.pushViewController(viewController, animated: true)
        } else {
            let navigationController = UINavigationController(rootViewController: viewController)
            navigationController.isNavigationBarHidden = true
            navigationController.modalPresentationStyle = .overCurrentContext
            topViewController?.present(navigationController, animated: true)
        }
    }
}
