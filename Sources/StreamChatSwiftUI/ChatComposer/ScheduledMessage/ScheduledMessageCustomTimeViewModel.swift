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

    @Published private(set) var earliestDate: Date
    @Published private(set) var latestDate: Date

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
    ///   - channelController: The controller of the channel the message is scheduled in. The config of its channel has
    ///   the earliest and the latest time, and it checks the message for scheduling at the picked time.
    ///   - usage: How many scheduled messages the current user has, and the limits of the app.
    ///   - text: The text of the message, which can't be a slash command. `nil` isn't checked.
    ///   - quotedMessageId: The quoted message, which can't be deleted. `nil` isn't checked.
    ///   - onSchedule: Schedules the message at the given date and dismisses the view, without waiting for the server.
    public init(
        channelController: ChatChannelController,
        usage: ScheduledMessagesUsage?,
        text: String? = nil,
        quotedMessageId: MessageId? = nil,
        onSchedule: @escaping @MainActor (Date) -> Void
    ) {
        self.channelController = channelController
        self.usage = usage
        self.text = text
        self.quotedMessageId = quotedMessageId
        self.onSchedule = onSchedule
        let (earliestDate, latestDate) = Self.dateLimits(in: channelController.channel)
        self.earliestDate = earliestDate
        self.latestDate = latestDate
        date = min(max(Date.tomorrowMorning ?? earliestDate, earliestDate), latestDate)
        validatePickedDate()
    }

    /// The dates that can be picked.
    public var dateRange: ClosedRange<Date> {
        earliestDate...max(earliestDate, latestDate)
    }

    /// The error to show, for example that the picked time is too soon or too far ahead. It is the result of checking
    /// the message for scheduling at the picked time. `nil` when the message can be scheduled.
    public var errorText: String? {
        validationError.map { error in
            channelController.channel.map { utils.scheduledMessagesConfig.validationErrorFormatter.format(error, channel: $0) }
                ?? L10n.Composer.ScheduleMessage.Error.generic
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
        updateDateLimits()
        guard pickedDate > earliestDate else {
            date = earliestDate.addingTimeInterval(60)
            return
        }
        validatePickedDate()
    }

    // Moves the earliest and the latest time to the current time.
    private func updateDateLimits() {
        let (earliestDate, latestDate) = Self.dateLimits(in: channelController.channel)
        // The limits change once a minute, the view doesn't need an update in between.
        guard earliestDate != self.earliestDate || latestDate != self.latestDate else { return }
        self.earliestDate = earliestDate
        self.latestDate = latestDate
    }

    /// Schedules the message at the picked time, unless validation fails, for example when the time became too soon
    /// while the view was shown. It doesn't wait for the server.
    open func confirm() {
        updateDateLimits()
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
