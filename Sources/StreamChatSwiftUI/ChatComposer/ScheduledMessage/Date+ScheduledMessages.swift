//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat

extension Date {
    static var tomorrowMorning: Date? {
        tomorrow(atHour: 9)
    }

    static var tomorrowAfternoon: Date? {
        tomorrow(atHour: 13)
    }

    // Searched from the start of tomorrow, so on a Monday it is the Monday of the next week.
    static var nextMondayMorning: Date? {
        startOfTomorrow.flatMap {
            Calendar.current.nextDate(
                after: $0,
                matching: DateComponents(hour: 9, minute: 0, weekday: 2),
                matchingPolicy: .nextTime
            )
        }
    }

    func roundedToMinute(_ rule: FloatingPointRoundingRule) -> Date {
        Date(timeIntervalSinceReferenceDate: (timeIntervalSinceReferenceDate / 60).rounded(rule) * 60)
    }

    private static var startOfTomorrow: Date? {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date()))
    }

    private static func tomorrow(atHour hour: Int) -> Date? {
        startOfTomorrow.flatMap { Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: $0) }
    }
}

extension ChannelConfig {
    // A minute when the app has no minimum lead time.
    var scheduledMessagesMinLeadTimeOrDefault: TimeInterval {
        scheduledMessagesMinLeadTime ?? 60
    }

    // Whole minutes, like the server keeps them.
    var scheduledMessagesEarliestDate: Date {
        Date().addingTimeInterval(scheduledMessagesMinLeadTimeOrDefault).roundedToMinute(.up)
    }

    // Whole minutes, like the server keeps them. The distant future when the app has no maximum lead time.
    var scheduledMessagesLatestDate: Date {
        scheduledMessagesMaxLeadTime.map { Date().addingTimeInterval($0).roundedToMinute(.down) } ?? .distantFuture
    }
}
