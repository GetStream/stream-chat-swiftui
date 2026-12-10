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

    /// How many scheduled messages the current user has, and the limits of the app.
    public let usage: ScheduledMessagesUsage?

    @Injected(\.utils) private var utils

    private let isRescheduling: Bool
    private let channelController: ChatChannelController
    private let onSchedule: @MainActor (Date) -> Void

    /// Creates the view model.
    /// - Parameters:
    ///   - channelController: The controller of the channel the message is scheduled in. The config of its channel has
    ///   the earliest and the latest time.
    ///   - usage: How many scheduled messages the current user has, and the limits of the app.
    ///   - scheduledMessage: The scheduled message to reschedule, `nil` for a new message. The picker starts at its date.
    ///   The picker starts at tomorrow 09:00 for a new message, and for a date at or before the earliest time, like that
    ///   of a failed message.
    ///   - onSchedule: Schedules the message at the given date and dismisses the view, without waiting for the server.
    public init(
        channelController: ChatChannelController,
        usage: ScheduledMessagesUsage?,
        scheduledMessage: ScheduledMessage? = nil,
        onSchedule: @escaping @MainActor (Date) -> Void
    ) {
        self.channelController = channelController
        self.usage = usage
        isRescheduling = scheduledMessage != nil
        self.onSchedule = onSchedule
        let (earliestDate, latestDate) = Self.dateLimits(in: channelController.channel)
        if let initialDate = scheduledMessage?.scheduledAt, initialDate > earliestDate {
            date = min(initialDate, latestDate)
        } else {
            date = min(max(Date.tomorrowMorning ?? earliestDate, earliestDate), latestDate)
        }
    }

    /// The dates that can be picked.
    public var dateRange: ClosedRange<Date> {
        earliestDate...max(earliestDate, latestDate)
    }

    /// The title of the view. It tells apart scheduling a new message and rescheduling a scheduled message.
    public var title: String {
        isRescheduling ? L10n.ScheduledMessages.Reschedule.title : L10n.Composer.ScheduleMessage.title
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

    /// The notice above the date picker when the current user reached the limit of scheduled messages, `nil` otherwise.
    public var limitNoticeTitle: String? {
        guard let usage, let limit = usage.userLimit, usage.userCount >= limit else { return nil }
        return L10n.Composer.ScheduleMessage.limitNotice(limit)
    }

    /// Whether the message can be scheduled. It can't when the current user reached the limit of scheduled messages.
    public var canConfirm: Bool {
        limitNoticeTitle == nil
    }

    private var countText: String? {
        guard let usage, let limit = usage.channelLimit else { return nil }
        return L10n.Composer.ScheduleMessage.Note.count(usage.channelCount, limit)
    }

    private func timeZoneText(for timeZone: TimeZone) -> String {
        L10n.Composer.ScheduleMessage.Note.timeZone(utils.scheduledMessageDateFormatter.formatTimeZone(timeZone))
    }

    private func didPickDate() {
        guard pickedDate <= earliestDate else { return }
        date = earliestDate.addingTimeInterval(60)
    }

    /// Schedules the message at the picked time. It doesn't wait for the server.
    open func confirm() {
        guard canConfirm else { return }
        onSchedule(pickedDate)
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
