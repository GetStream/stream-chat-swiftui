//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import Foundation
import StreamChat

/// The view model of `ScheduledMessageCustomTimeView`.
@MainActor open class ScheduledMessageCustomTimeViewModel: ObservableObject {
    /// The picked date and time.
    ///
    /// A time at or before the earliest time is moved to a minute after the earliest time. The date picker picks such a
    /// time when today is tapped after the time it shows has passed.
    @Published public var date: Date {
        didSet {
            // The date picker keeps showing the time of the tapped day. A date set after it handled the tap redraws it.
            DispatchQueue.main.async { [weak self] in
                self?.didPickDate()
            }
        }
    }

    @Published private var validationError: Error?

    /// How many scheduled messages the current user has, and the limits of the app.
    public let usage: ScheduledMessagesUsage?

    @Injected(\.utils) private var utils

    private let channelController: ChatChannelController
    private let text: String?
    private let quotedMessageId: MessageId?
    private let onSchedule: @MainActor (Date) -> Void

    /// Creates the view model.
    /// - Parameters:
    ///   - channel: The channel the message is scheduled in. Its config has the earliest and the latest time.
    ///   - usage: How many scheduled messages the current user has, next to the limits of the app.
    ///   - initialDate: The date picked first, for example the current date of a rescheduled message. A date that is too
    ///   soon is kept, so the sheet shows why it can't be confirmed. Tomorrow at 09:00 when `nil` or in the past, like the
    ///   date of a failed message.
    ///   - validate: Checks the message at the given date with the checks the SDK runs on the device before saving it,
    ///   for example with `ChatChannelController.validateForScheduling`, and completes with the error, if there is one.
    ///   - onSchedule: Schedules the message at the given date and closes the sheet, without waiting for the server.
    public init(
        usage: ScheduledMessagesUsage?,
        initialDate: Date? = nil,
        validate: @escaping @MainActor (Date, @escaping @MainActor (Error?) -> Void) -> Void,
        onSchedule: @escaping @MainActor (Date) -> Void
    ) {
        self.channelController = channelController
        self.usage = usage
        self.text = text
        self.quotedMessageId = quotedMessageId
        self.onSchedule = onSchedule
        let dateLimits = Self.dateLimits(for: channel.config)
        earliestDate = dateLimits.earliest
        latestDate = dateLimits.latest
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date()))
        let tomorrowMorning = tomorrow.flatMap { calendar.date(bySettingHour: 9, minute: 0, second: 0, of: $0) }
        if let initialDate, initialDate > Date() {
            date = min(initialDate, dateLimits.latest ?? .distantFuture)
        } else {
            date = min(max(tomorrowMorning ?? dateLimits.earliest, dateLimits.earliest), dateLimits.latest ?? .distantFuture)
        }
        validatePickedDate()
    }

    /// The dates that can be picked.
    ///
    /// It starts at the picked date when that became too soon. The picker would show the earliest time otherwise,
    /// next to the error about the picked date.
    public var dateRange: ClosedRange<Date> {
        min(earliestDate, date)...max(earliestDate, latestDate ?? .distantFuture)
    }

    /// The error to show, for example that the picked time is too soon or too far ahead. It is the result of checking
    /// the message for scheduling at the picked time. `nil` when the message can be scheduled.
    public var errorText: String? {
        validationError.map {
            utils.scheduledMessagesConfig.failureFormatter.format($0, channel: channelController.channel, editing: false)
        }
    }

    /// A Boolean value indicating whether the message can be scheduled at the picked time.
    public var canConfirm: Bool {
        validationError == nil
    }

    /// The title of the note below the date picker. It is the number of scheduled messages in the channel next to the
    /// channel limit, or the time zone of the picked time when the channel has no limit.
    public func noteTitle(timeZone: TimeZone) -> String {
        countText ?? timeZoneText(for: timeZone)
    }

    /// The description of the note. It is the time zone of the picked time when the title is the count, `nil` otherwise.
    public func noteDescription(timeZone: TimeZone) -> String? {
        countText == nil ? nil : timeZoneText(for: timeZone)
    }

    private var countText: String? {
        guard let usage, let limit = usage.channelLimit else { return nil }
        return L10n.Composer.ScheduleMessage.Note.count(usage.channelCount, limit)
    }

    private func timeZoneText(for timeZone: TimeZone) -> String {
        L10n.Composer.ScheduleMessage.Note.timeZone(utils.scheduledMessagesConfig.dateFormatter.formatTimeZone(timeZone))
    }

    private func didPickDate() {
        guard pickedDate > earliestDate else {
            date = earliestDate.addingTimeInterval(60)
            return
        }
        validatePickedDate()
    }

    /// Schedules the message at the picked time, unless validation fails, for example when the time became too soon
    /// while the view was shown. It doesn't wait for the server.
    open func confirm() {
        let date = pickedDate
        validatePickedDate { [weak self] error in
            guard let self else { return }
            if error == nil {
                onSchedule(date)
            } else if let errorText {
                ComposerAccessibilityAnnouncer.announce(errorText)
            }
        }
    }

    private func validatePickedDate(completion: (@MainActor (Error?) -> Void)? = nil) {
        let date = pickedDate
        channelController.validateForScheduling(text: text, quotedMessageId: quotedMessageId, scheduledAt: date) { [weak self] error in
            // A check of a time picked before is out of date.
            guard let self, date == pickedDate else { return }
            validationError = error
            completion?(error)
        }
    }

    var earliestDate: Date {
        Self.dateLimits(in: channelController.channel).earliest
    }

    private var latestDate: Date {
        Self.dateLimits(in: channelController.channel).latest
    }

    // A controller whose channel isn't loaded has no config, so the picker has no limits.
    private static func dateLimits(in channel: ChatChannel?) -> (earliest: Date, latest: Date) {
        guard let config = channel?.config else { return (Date(), .distantFuture) }
        return (config.scheduledMessagesEarliestDate, config.scheduledMessagesLatestDate)
    }

    // The picker keeps the seconds of the date it started with. The server keeps whole minutes only.
    private var pickedDate: Date {
        date.roundedToMinute(.down)
    }
}
