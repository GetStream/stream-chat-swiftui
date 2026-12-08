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

    /// A formatter that converts why a message can't be scheduled, or why a scheduled message failed, to textual
    /// representation, for example that the picked time is too soon.
    public var failureFormatter: ScheduledMessageFailureFormatter

    /// Creates the configuration. The SDK's default formatters are used for the parameters that are left out.
    public init(
        dateFormatter: ScheduledMessageDateFormatter = DefaultScheduledMessageDateFormatter(),
        failureFormatter: ScheduledMessageFailureFormatter = DefaultScheduledMessageFailureFormatter()
    ) {
        self.dateFormatter = dateFormatter
        self.failureFormatter = failureFormatter
    }
}
