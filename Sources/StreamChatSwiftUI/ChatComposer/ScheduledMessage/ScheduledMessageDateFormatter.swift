//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation

// Formatting rules for the day, which is followed by the time:
// - A day up to 6 days ahead that the locale has a name for: the name, for example "Today", "Tomorrow" or the French "Après-demain"
// - Another day up to 6 days ahead: the weekday, for example "Monday"
// - Another day of the current year: "Fri, Oct 23"
// - Another year: "Fri, Oct 23, 2027"
class ScheduledMessageDateFormatter {
    private let calendar: Calendar
    private let relativeDateFormatter: DateFormatter
    private let dateFormatter: DateFormatter
    private let weekdayFormatter: DateFormatter
    private let dayFormatter: DateFormatter
    private let dayWithYearFormatter: DateFormatter
    private let timeFormatter: DateFormatter
    private let timeZoneFormatter: DateFormatter

    init(calendar: Calendar = .autoupdatingCurrent, locale: Locale = .autoupdatingCurrent) {
        self.calendar = calendar
        let makeFormatter: (String?) -> DateFormatter = { template in
            let formatter = DateFormatter()
            formatter.calendar = calendar
            formatter.timeZone = calendar.timeZone
            formatter.locale = locale
            if let template {
                formatter.setLocalizedDateFormatFromTemplate(template)
            }
            return formatter
        }
        relativeDateFormatter = makeFormatter(nil)
        relativeDateFormatter.dateStyle = .medium
        relativeDateFormatter.timeStyle = .none
        relativeDateFormatter.doesRelativeDateFormatting = true
        dateFormatter = makeFormatter(nil)
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none
        weekdayFormatter = makeFormatter("EEEE")
        dayFormatter = makeFormatter("EEEMMMd")
        dayWithYearFormatter = makeFormatter("EEEMMMdy")
        timeFormatter = makeFormatter(nil)
        timeFormatter.dateStyle = .none
        timeFormatter.timeStyle = .short
        timeZoneFormatter = makeFormatter(nil)
        timeZoneFormatter.dateFormat = "O"
        // The day starts the text, so it is capitalized in every locale. The date without a relative name is compared
        // with the relative day, so it uses the same context.
        [relativeDateFormatter, dateFormatter, weekdayFormatter, dayFormatter, dayWithYearFormatter].forEach {
            $0.formattingContext = .beginningOfSentence
        }
    }

    func format(_ date: Date) -> String {
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: Date()),
            to: calendar.startOfDay(for: date)
        ).day ?? 0
        let day: String
        switch days {
        case 0...6:
            // Locales name a different number of days, for example the French "après-demain".
            let relativeDay = relativeDateFormatter.string(from: date)
            day = relativeDay != dateFormatter.string(from: date) ? relativeDay : weekdayFormatter.string(from: date)
        default:
            day = formatAbsoluteDay(date)
        }
        return L10n.ScheduledMessages.Date.dayAtTime(day, timeFormatter.string(from: date))
    }

    func formatAbsolute(_ date: Date) -> String {
        L10n.ScheduledMessages.Date.dayAtTime(formatAbsoluteDay(date), timeFormatter.string(from: date))
    }

    func formatTimeZone(_ timeZone: TimeZone) -> String {
        timeZoneFormatter.timeZone = timeZone
        return timeZoneFormatter.string(from: Date())
    }

    private func formatAbsoluteDay(_ date: Date) -> String {
        let isCurrentYear = calendar.isDate(date, equalTo: Date(), toGranularity: .year)
        return (isCurrentYear ? dayFormatter : dayWithYearFormatter).string(from: date)
    }
}
