import Foundation

struct SnsLinkItem: Identifiable, Equatable {
    let id: String
    let platform: SnsPlatform
    let username: String
    let status: SnsLinkStatus

    init(id: String, platform: SnsPlatform, username: String, status: SnsLinkStatus) {
        self.id = id
        self.platform = platform
        self.username = username
        self.status = status
    }

    init?(response: SnsLinkResponse) {
        guard let platform = SnsPlatform(rawValue: response.snsPlatform) else { return nil }
        self.init(
            id: response.snsLinkId,
            platform: platform,
            username: response.username,
            status: SnsLinkStatus(rawValue: response.status) ?? .expired
        )
    }
}

struct SnsLinkPlatformGroup: Identifiable, Equatable {
    let platform: SnsPlatform
    let items: [SnsLinkItem]

    var id: SnsPlatform { platform }
}
