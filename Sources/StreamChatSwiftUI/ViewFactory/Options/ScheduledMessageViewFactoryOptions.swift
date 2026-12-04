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

/// Options for creating the scheduled message list actions view.
public final class ScheduledMessageListActionsViewOptions: Sendable {
    /// The scheduled message the actions belong to.
    public let scheduledMessage: ScheduledMessage
    /// Copies the text of the scheduled message.
    public let onCopyText: @MainActor () -> Void
    /// Deletes the scheduled message, after asking for confirmation.
    public let onDelete: @MainActor () -> Void
    /// Opens the composer for editing the scheduled message. `nil` hides the action, for example when the current user
    /// can't schedule messages in the channel.
    public let onEdit: (@MainActor () -> Void)?
    /// Opens the view for picking a new time. `nil` hides the action, for example when the current user can't schedule
    /// messages in the channel.
    public let onReschedule: (@MainActor () -> Void)?
    /// Sends the scheduled message right away.
    public let onSendNow: @MainActor () -> Void

    public init(
        scheduledMessage: ScheduledMessage,
        onCopyText: @escaping @MainActor () -> Void,
        onDelete: @escaping @MainActor () -> Void,
        onEdit: (@MainActor () -> Void)?,
        onReschedule: (@MainActor () -> Void)?,
        onSendNow: @escaping @MainActor () -> Void
    ) {
        self.scheduledMessage = scheduledMessage
        self.onCopyText = onCopyText
        self.onDelete = onDelete
        self.onEdit = onEdit
        self.onReschedule = onReschedule
        self.onSendNow = onSendNow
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

    public init(scheduledMessage: ScheduledMessage) {
        self.scheduledMessage = scheduledMessage
    }
}

/// Options for creating the scheduled message list loading view.
public final class ScheduledMessageListLoadingViewOptions: Sendable {
    public init() {}
}

/// Options for getting the supported scheduled message list actions.
public final class SupportedScheduledMessageListActionsOptions: Sendable {
    /// The scheduled message the actions belong to.
    public let scheduledMessage: ScheduledMessage
    /// Copies the text of the scheduled message.
    public let onCopyText: @MainActor () -> Void
    /// Deletes the scheduled message, after asking for confirmation.
    public let onDelete: @MainActor () -> Void
    /// Opens the composer for editing the scheduled message. `nil` hides the action, for example when the current user
    /// can't schedule messages in the channel.
    public let onEdit: (@MainActor () -> Void)?
    /// Opens the view for picking a new time. `nil` hides the action, for example when the current user can't schedule
    /// messages in the channel.
    public let onReschedule: (@MainActor () -> Void)?
    /// Sends the scheduled message right away.
    public let onSendNow: @MainActor () -> Void

    public init(
        scheduledMessage: ScheduledMessage,
        onCopyText: @escaping @MainActor () -> Void,
        onDelete: @escaping @MainActor () -> Void,
        onEdit: (@MainActor () -> Void)?,
        onReschedule: (@MainActor () -> Void)?,
        onSendNow: @escaping @MainActor () -> Void
    ) {
        self.scheduledMessage = scheduledMessage
        self.onCopyText = onCopyText
        self.onDelete = onDelete
        self.onEdit = onEdit
        self.onReschedule = onReschedule
        self.onSendNow = onSendNow
    }
}
