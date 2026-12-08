//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Options for creating the avatar of the channel of a scheduled message.
public final class ScheduledMessageChannelAvatarViewOptions: Sendable {
    /// The channel to display the avatar for.
    public let channel: ScheduledMessageChannel
    /// The size of the avatar.
    public let size: CGFloat

    public init(channel: ScheduledMessageChannel, size: CGFloat) {
        self.channel = channel
        self.size = size
    }
}

/// Options for creating the list of the current user's scheduled messages in a channel.
public final class ScheduledMessageListViewOptions: Sendable {
    /// The controller of the channel to list the scheduled messages of.
    public let channelController: ChatChannelController
    /// The thread to list the scheduled messages of, `nil` for the whole channel.
    public let parentMessageId: MessageId?
    /// The title of the list, `nil` for the default title.
    public let title: String?

    /// Creates the options.
    /// - Parameters:
    ///   - channelController: The controller of the channel to list the scheduled messages of.
    ///   - parentMessageId: The thread to list the scheduled messages of, `nil` for the whole channel.
    ///   - title: The title of the list, `nil` for the default title.
    public init(
        channelController: ChatChannelController,
        parentMessageId: MessageId? = nil,
        title: String? = nil
    ) {
        self.channelController = channelController
        self.parentMessageId = parentMessageId
        self.title = title
    }
}

/// Options for creating the scheduled message list actions view.
public final class ScheduledMessageListActionsViewOptions: Sendable {
    /// The scheduled message the actions belong to.
    public let scheduledMessage: ScheduledMessage
    /// The actions of the scheduled message.
    public let actions: [ScheduledMessageListAction]

    public init(
        scheduledMessage: ScheduledMessage,
        actions: [ScheduledMessageListAction]
    ) {
        self.scheduledMessage = scheduledMessage
        self.actions = actions
    }
}

/// Options for creating the empty scheduled messages view.
public final class EmptyScheduledMessagesViewOptions: Sendable {
    public init() {}
}

/// Options for creating the scheduled message list divider item.
public final class ScheduledMessageListDividerItemOptions: Sendable {
    public init() {}
}

/// Options for creating the view shown when loading the scheduled messages failed.
public final class ScheduledMessageListErrorViewOptions: Sendable {
    /// Called when the retry button is tapped.
    public let onRetry: @MainActor () -> Void

    public init(onRetry: @escaping @MainActor () -> Void) {
        self.onRetry = onRetry
    }
}

/// Options for creating the scheduled message list header view modifier.
public final class ScheduledMessageListHeaderViewModifierOptions: Sendable {
    /// The title to display in the header.
    public let title: String

    public init(title: String) {
        self.title = title
    }
}

/// Options for creating the scheduled message list item.
public final class ScheduledMessageListItemOptions: Sendable {
    /// The scheduled message to display.
    public let scheduledMessage: ScheduledMessage
    /// Why the message failed, shown when its status is failed.
    public let failureText: String

    public init(scheduledMessage: ScheduledMessage, failureText: String) {
        self.scheduledMessage = scheduledMessage
        self.failureText = failureText
    }
}

/// Options for creating the scheduled message list loading view.
public final class ScheduledMessageListLoadingViewOptions: Sendable {
    public init() {}
}
