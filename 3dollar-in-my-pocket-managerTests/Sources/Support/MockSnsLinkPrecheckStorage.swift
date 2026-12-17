import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockSnsLinkPrecheckStorage: SnsLinkPrecheckStorage {
    var isInstagramPrecheckHidden: Bool
    var hasConnectedInstagram: Bool

    init(isInstagramPrecheckHidden: Bool = false, hasConnectedInstagram: Bool = false) {
        self.isInstagramPrecheckHidden = isInstagramPrecheckHidden
        self.hasConnectedInstagram = hasConnectedInstagram
    }
}
