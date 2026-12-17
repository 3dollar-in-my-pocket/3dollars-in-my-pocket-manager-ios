import Foundation

struct SnsLinkConnectRequest: Encodable, Equatable {
    let state: String
    let handoff: String
}
