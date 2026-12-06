enum DeeplinkPath: String {
    case reviewList
    case home
    case storePreferences = "store-preferences"
    case setting = "my"
    case store
    case unknown
    
    init(value: String) {
        self = DeeplinkPath(rawValue: value) ?? .unknown
    }
}

extension DeeplinkPath {
    var path: String {
        rawValue
    }
}
