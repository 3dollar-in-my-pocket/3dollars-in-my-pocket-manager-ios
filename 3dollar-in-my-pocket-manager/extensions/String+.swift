import Foundation
import UIKit

extension String {
    var localized: String {
      return NSLocalizedString(self, tableName: "Localizations", value: self, comment: "")
    }
    
    var localizable: String {
        return NSLocalizedString(self, tableName: "Localizable", comment: "")
    }

    var createdAtFormatted: String {
        let date = DateUtils.toDate(dateString: self)
        let timeDiff = abs(date.timeIntervalSinceNow)
        let second = Int(timeDiff)
        
        let minuteInSeconds = 60
        let hourInSeconds = 60 * minuteInSeconds
        let dayInSeconds = hourInSeconds * 24
        let twoDayInSeconds = dayInSeconds * 2
        
        
        switch second {
        case 0...minuteInSeconds:
            return "방금 전"
        case minuteInSeconds...hourInSeconds:
            let minutes = second / 60
            return "\(minutes)분 전"
        case hourInSeconds...dayInSeconds:
            let hour = second / hourInSeconds
            return "\(hour)시간 전"
        case dayInSeconds...twoDayInSeconds:
            let days = second / dayInSeconds
            return "\(days)일 전"
        default:
            let formattedDate = DateUtils.toString(date: date, format: "yyyy년MM월dd일")
            
            return formattedDate
            
        }
    }
    
    var isNotEmpty: Bool {
        return !isEmpty
    }
    
    var camelCase: String {
        let components = self.split(separator: "_")

        let camelCase = components.enumerated().map { index, word in
            if index == 0 {
                return word.lowercased()
            } else {
                return word.capitalized
            }
        }.joined()
        
        return camelCase
    }
    
    func width(font: UIFont, height: CGFloat) -> CGFloat {
        return NSAttributedString(string: self, attributes: [NSAttributedString.Key.font: font])
            .width(height: height)
    }
    
    func height(font: UIFont?, width: CGFloat) -> CGFloat {
        guard let font = font else { return .zero }
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        let height = (self as NSString).boundingRect(
            with: constraintRect,
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font as Any],
            context: nil
        ).height
        
        return height
    }
}
