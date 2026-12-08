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

    /// Creates the configuration. The SDK's default formatter is used when `dateFormatter` is left out.
    public init(dateFormatter: ScheduledMessageDateFormatter = DefaultScheduledMessageDateFormatter()) {
        self.dateFormatter = dateFormatter
    }
}
