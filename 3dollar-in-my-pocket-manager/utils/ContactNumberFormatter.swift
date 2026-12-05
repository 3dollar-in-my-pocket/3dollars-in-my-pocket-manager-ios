import Foundation

enum ContactNumberFormatter {
    private enum NumberKind {
        case mobile
        case seoul
        case safeNumber
        case representative
        case threeDigitArea
        case unknown

        init(digits: String) {
            if digits.hasPrefix("01") {
                self = .mobile
            } else if digits.hasPrefix("02") {
                self = .seoul
            } else if digits.hasPrefix("050") {
                self = .safeNumber
            } else if digits.hasPrefix("15") || digits.hasPrefix("16") || digits.hasPrefix("18") {
                self = .representative
            } else if digits.hasPrefix("0") {
                self = .threeDigitArea
            } else {
                self = .unknown
            }
        }

        var prefixLength: Int {
            switch self {
            case .seoul:
                return 2
            case .safeNumber, .representative:
                return 4
            case .mobile, .threeDigitArea:
                return 3
            case .unknown:
                return 0
            }
        }

        var maxDigitCount: Int {
            switch self {
            case .seoul:
                return 10
            case .safeNumber:
                return 12
            case .representative:
                return 8
            case .mobile, .threeDigitArea:
                return 11
            case .unknown:
                return 12
            }
        }
    }

    static func digits(of text: String) -> String {
        return text.filter(\.isASCIIDigit)
    }

    static func format(_ text: String) -> String {
        let allDigits = digits(of: text)
        let kind = NumberKind(digits: allDigits)
        let digits = String(allDigits.prefix(kind.maxDigitCount))

        switch kind {
        case .unknown:
            return digits
        case .mobile:
            return joined(splitting: digits, lengths: [3, 4, 4])
        case .representative:
            return joined(splitting: digits, lengths: [4, 4])
        case .safeNumber:
            return joined(splitting: digits, lengths: [4, 4, 4])
        case .seoul, .threeDigitArea:
            let prefix = String(digits.prefix(kind.prefixLength))
            let subscriberNumber = String(digits.dropFirst(kind.prefixLength))
            return ([prefix] + splitSubscriberNumber(subscriberNumber)).filter { !$0.isEmpty }.joined(separator: "-")
        }
    }

    private static func splitSubscriberNumber(_ number: String) -> [String] {
        let middleLength = number.count >= 8 ? 4 : 3
        guard number.count > middleLength else { return [number] }
        return [String(number.prefix(middleLength)), String(number.dropFirst(middleLength))]
    }

    private static func joined(splitting digits: String, lengths: [Int]) -> String {
        var remaining = Substring(digits)
        var groups: [String] = []
        for length in lengths where !remaining.isEmpty {
            groups.append(String(remaining.prefix(length)))
            remaining = remaining.dropFirst(length)
        }
        return groups.joined(separator: "-")
    }
}

private extension Character {
    var isASCIIDigit: Bool {
        return ("0"..."9").contains(self)
    }
}
