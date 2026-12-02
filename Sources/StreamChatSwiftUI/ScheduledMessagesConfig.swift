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

    /// Returns the actions for picking when to send a message, shown after a long press on the send message button.
    public var supportedScheduledMessageComposerActions: @MainActor (SupportedScheduledMessageComposerActionsOptions) -> [ScheduledMessageComposerAction]

    /// Returns the actions of a scheduled message, shown when the message is tapped in the scheduled message list.
    public var supportedScheduledMessageListActions: @MainActor (SupportedScheduledMessageListActionsOptions) -> [ScheduledMessageListAction]

    /// A formatter that converts why a message can't be scheduled to textual representation, for example that the
    /// picked time is too soon.
    public var validationErrorFormatter: ScheduledMessageValidationErrorFormatter

    /// Creates the configuration. The SDK's default formatters and actions are used for the parameters that are left out.
    public init(
        dateFormatter: ScheduledMessageDateFormatter = DefaultScheduledMessageDateFormatter(),
        failureFormatter: ScheduledMessageFailureFormatter = DefaultScheduledMessageFailureFormatter(),
        supportedScheduledMessageComposerActions: @escaping @MainActor (SupportedScheduledMessageComposerActionsOptions) -> [ScheduledMessageComposerAction] = ScheduledMessageComposerAction.defaultActions(for:),
        supportedScheduledMessageListActions: @escaping @MainActor (SupportedScheduledMessageListActionsOptions) -> [ScheduledMessageListAction] = ScheduledMessageListAction.defaultActions(for:),
        validationErrorFormatter: ScheduledMessageValidationErrorFormatter = DefaultScheduledMessageValidationErrorFormatter()
    ) {
        self.dateFormatter = dateFormatter
        self.failureFormatter = failureFormatter
        self.supportedScheduledMessageComposerActions = supportedScheduledMessageComposerActions
        self.supportedScheduledMessageListActions = supportedScheduledMessageListActions
        self.validationErrorFormatter = validationErrorFormatter
    }
}
