import Foundation

enum DeepLinkDestination: Equatable {
    case reviewList
    case home
    case storePreferences
    case setting
    case store(MyPageSubTabType)
    
    static let storeTabQueryName = "tab"
    
    init?(urlString: String, scheme: String) {
        guard let components = URLComponents(string: urlString),
              components.scheme == scheme,
              let host = components.host,
              host.isEmpty == false else { return nil }
        
        let path = host + components.path
        
        switch DeeplinkPath(value: path) {
        case .reviewList:
            self = .reviewList
        case .home:
            self = .home
        case .storePreferences:
            self = .storePreferences
        case .setting:
            self = .setting
        case .store:
            let tabValue = components.queryItems?.first { $0.name == Self.storeTabQueryName }?.value
            self = .store(MyPageSubTabType(deepLinkTabValue: tabValue))
        case .unknown:
            return nil
        }
    }
}
