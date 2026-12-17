import Foundation

enum SnsLinkFailureReason: String, Equatable {
    case denied = "DENIED"
    case expiredRequest = "EXPIRED_REQUEST"
    case failed = "FAILED"

    init(resultValue: String?) {
        self = resultValue.flatMap(SnsLinkFailureReason.init(rawValue:)) ?? .failed
    }
}

enum SnsLinkCallbackResult: Equatable {
    case authorized(snsPlatform: String?, request: SnsLinkConnectRequest)
    case failed(SnsLinkFailureReason)

    init(url: URL) {
        let queryItems = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let value: (String) -> String? = { name in
            queryItems.first { $0.name == name }?.value.flatMap { $0.isEmpty ? nil : $0 }
        }

        if let state = value("state"), let handoff = value("handoff") {
            self = .authorized(snsPlatform: value("snsPlatform"), request: SnsLinkConnectRequest(state: state, handoff: handoff))
        } else {
            self = .failed(SnsLinkFailureReason(resultValue: value("result")))
        }
    }
}
