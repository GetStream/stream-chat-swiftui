//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat

/// A formatter that converts why a message can't be scheduled to textual representation.
public protocol ScheduledMessageValidationErrorFormatter {
    /// Formats why a message can't be scheduled, for example "Pick a time at least 1 minute from now".
    /// - Parameters:
    ///   - error: The error of checking or scheduling the message, for example from
    ///   `ChatChannelController.validateForScheduling`.
    ///   - channel: The channel the message is scheduled in. Its config has the limits that some texts mention.
    ///   - editing: A Boolean value indicating whether an existing scheduled message is changed. Changing it can't send
    ///   it right away, so the text for a time that is too soon asks for a later time.
    func format(_ error: Error, channel: ChatChannel, editing: Bool) -> String
}

/// The default scheduled message validation error formatter.
///
/// An error without its own text is formatted as "Couldn't schedule message. Try again".
open class DefaultScheduledMessageValidationErrorFormatter: ScheduledMessageValidationErrorFormatter {
    /// Creates the formatter.
    public init() {}

    open func format(_ error: Error, channel: ChatChannel, editing: Bool) -> String {
        let config = channel.config
        switch error {
        case is ClientError.ScheduledMessageHasACommand:
            return L10n.Composer.ScheduleMessage.Error.command
        case is ClientError.ScheduledMessageIsTooSoon where editing:
            return L10n.Composer.ScheduleMessage.Error.tooSoonEdit
        case is ClientError.ScheduledMessageIsTooSoon:
            let formatter = DateComponentsFormatter()
            formatter.allowedUnits = [.day, .hour, .minute]
            formatter.unitsStyle = .full
            return L10n.Composer.ScheduleMessage.Error.tooSoon(formatter.string(from: config.scheduledMessagesMinLeadTimeOrDefault) ?? "")
        case is ClientError.ScheduledMessageIsTooFarAhead:
            return L10n.Composer.ScheduleMessage.Error.tooFar
        case is ClientError.ScheduledMessageQuotesADeletedMessage:
            return L10n.Composer.ScheduleMessage.Error.quoteDeleted
        case is ClientError.ScheduledMessagesChannelLimitReached:
            return config.scheduledMessagesMaxPerChannel.map { L10n.Composer.ScheduleMessage.Error.channelLimit($0) } ?? L10n.Composer.ScheduleMessage.Error.generic
        case is ClientError.ScheduledMessagesUserLimitReached:
            return config.scheduledMessagesMaxPerUser.map { L10n.Composer.ScheduleMessage.Error.userLimit($0) } ?? L10n.Composer.ScheduleMessage.Error.generic
        default:
            return L10n.Composer.ScheduleMessage.Error.generic
        }
    }
}
