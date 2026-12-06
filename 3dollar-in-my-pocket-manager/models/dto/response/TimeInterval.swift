import Foundation

struct OperatingHours: Decodable, Hashable {
    var endTime: String
    var startTime: String
    
    init(
        endTime: String = DateUtils.toString(date: Date(), format: "HH:mm"),
        startTime: String = DateUtils.toString(date: Date(), format: "HH:mm")
    ) {
        self.endTime = endTime
        self.startTime = startTime
    }
}

extension OperatingHours {
    static func onTheHour(of date: Date, calendar: Calendar = .current) -> OperatingHours {
        let hour = calendar.component(.hour, from: date)
        let time = String(format: "%02d:00", hour)
        return OperatingHours(endTime: time, startTime: time)
    }
}
