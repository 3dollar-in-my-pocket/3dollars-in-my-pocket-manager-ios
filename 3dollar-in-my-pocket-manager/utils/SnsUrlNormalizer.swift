import Foundation

enum SnsUrlNormalizer {
    private static let schemes = ["http://", "https://"]
    private static let defaultScheme = "https://"

    static func normalize(_ snsUrl: String?) -> String? {
        guard let snsUrl else { return nil }
        let trimmed = snsUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isNotEmpty else { return trimmed }

        let lowercased = trimmed.lowercased()
        let hasScheme = schemes.contains { lowercased.hasPrefix($0) }
        return hasScheme ? trimmed : defaultScheme + trimmed
    }
}
