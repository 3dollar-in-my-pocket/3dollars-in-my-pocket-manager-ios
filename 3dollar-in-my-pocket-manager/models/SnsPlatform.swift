import Foundation

enum SnsPlatform: String, CaseIterable, Hashable {
    case threads = "THREADS"
    case instagram = "INSTAGRAM"
}

enum SnsLinkStatus: String {
    case connected = "CONNECTED"
    case expired = "EXPIRED"
}
