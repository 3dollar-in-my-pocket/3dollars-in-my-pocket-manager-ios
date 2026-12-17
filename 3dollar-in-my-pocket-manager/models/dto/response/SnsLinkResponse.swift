import Foundation

struct SnsLinkResponse: Decodable, Equatable {
    let snsLinkId: String
    let snsPlatform: String
    let status: String
    let username: String
    let connectedAt: String
}

struct SnsLinkListResponse: Decodable {
    let contents: [SnsLinkResponse]
}

struct SnsLinkAuthorizationResponse: Decodable {
    let authorizeUrl: String
}
