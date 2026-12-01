//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChatCommonUI

/// A configuration for scheduled messages.
///
/// - Important: Scheduled messages are disabled by default and need to be requested for your app.
/// See [Enabling scheduled messages](https://getstream.io/chat/docs/ios-swift/scheduled-messages/#enabling-scheduled-messages).
@MainActor public final class ScheduledMessagesConfig {
    /// A formatter that converts the date a scheduled message is sent at to textual representation.
    public var dateFormatter: ScheduledMessageDateFormatter

    /// A formatter that converts the failure of a scheduled message to textual representation.
    public var failureFormatter: ScheduledMessageFailureFormatter

    /// Returns the actions shown in the schedule message sheet, which opens with a long press on the send message button.
    public var supportedScheduledMessageComposerActions: @MainActor (SupportedScheduledMessageComposerActionsOptions) -> [ScheduledMessageComposerAction]

    /// Returns the actions shown in the sheet of a scheduled message, which opens when the message is tapped in the
    /// scheduled message list.
    public var supportedScheduledMessageActions: @MainActor (SupportedScheduledMessageActionsOptions) -> [ScheduledMessageAction]

    /// Creates the configuration. The SDK's default formatters and actions are used for the parameters that are left out.
    public init(
        dateFormatter: ScheduledMessageDateFormatter = DefaultScheduledMessageDateFormatter(),
        failureFormatter: ScheduledMessageFailureFormatter = DefaultScheduledMessageFailureFormatter(),
        supportedScheduledMessageTimeActions: @escaping @MainActor (SupportedScheduledMessageTimeActionsOptions) -> [ScheduledMessageTimeAction] = ScheduledMessageTimeAction.defaultActions(for:),
        supportedScheduledMessageActions: @escaping @MainActor (SupportedScheduledMessageActionsOptions) -> [ScheduledMessageAction] = ScheduledMessageAction.defaultActions(for:)
    ) {
        self.dateFormatter = dateFormatter
        self.failureFormatter = failureFormatter
        self.supportedScheduledMessageTimeActions = supportedScheduledMessageTimeActions
        self.supportedScheduledMessageActions = supportedScheduledMessageActions
    }
}
