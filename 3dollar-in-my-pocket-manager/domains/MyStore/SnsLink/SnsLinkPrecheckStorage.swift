import Foundation

protocol SnsLinkPrecheckStorage: AnyObject {
    var isInstagramPrecheckHidden: Bool { get set }
    var hasConnectedInstagram: Bool { get set }
}

final class SnsLinkPrecheckUserDefaultsStorage: SnsLinkPrecheckStorage {
    private enum Key {
        static let isInstagramPrecheckHidden = "KEY_SNS_LINK_INSTAGRAM_PRECHECK_HIDDEN"
        static let hasConnectedInstagram = "KEY_SNS_LINK_HAS_CONNECTED_INSTAGRAM"
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    var isInstagramPrecheckHidden: Bool {
        get { userDefaults.bool(forKey: Key.isInstagramPrecheckHidden) }
        set { userDefaults.set(newValue, forKey: Key.isInstagramPrecheckHidden) }
    }

    var hasConnectedInstagram: Bool {
        get { userDefaults.bool(forKey: Key.hasConnectedInstagram) }
        set { userDefaults.set(newValue, forKey: Key.hasConnectedInstagram) }
    }
}
