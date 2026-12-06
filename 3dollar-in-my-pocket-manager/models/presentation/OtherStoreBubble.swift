import Foundation

struct OtherStoreBubble: Equatable {
    enum Constant {
        static let maxCategoryCount = 2
        static let metersPerKilometer = 1000
    }

    let bossStoreId: String
    let name: String
    let isOpen: Bool
    let categoriesText: String
    let rating: Double?
    let distanceText: String
    let address: String

    init(store: BossStoreSimpleResponse) {
        self.bossStoreId = store.bossStoreId
        self.name = store.name
        self.isOpen = store.openStatus.status == .open
        self.categoriesText = store.categories
            .prefix(Constant.maxCategoryCount)
            .map(\.name)
            .joined(separator: " · ")
        self.rating = store.rating.map { ($0 * 10).rounded() / 10 }
        self.distanceText = Self.distanceText(meters: store.distance)
        self.address = store.address.fullAddress ?? ""
    }

    var statusText: String {
        return isOpen ? Strings.Home.OtherStore.open : Strings.Home.OtherStore.preparing
    }

    private static func distanceText(meters: Int) -> String {
        guard meters >= Constant.metersPerKilometer else {
            return Strings.Home.OtherStore.distanceMeter(meters)
        }
        let kilometers = Float(meters) / Float(Constant.metersPerKilometer)
        return Strings.Home.OtherStore.distanceKilometer(kilometers)
    }
}
