//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// A row of the scheduled message list: when the message is sent, its channel, a preview of its content and,
/// when there is one, why it failed or that it is being sent.
///
/// Part of the design system, where it is the `Chat / Mobile / Scheduled Message List Item` component.
public struct ScheduledMessageListItem<Factory: ViewFactory>: View {
    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    private let viewFactory: Factory
    private let scheduledMessage: ScheduledMessage

    /// Creates the row.
    /// - Parameters:
    ///   - viewFactory: The view factory used for creating the avatar of the channel.
    ///   - scheduledMessage: The scheduled message of the row.
    public init(viewFactory: Factory = DefaultViewFactory.shared, scheduledMessage: ScheduledMessage) {
        self.viewFactory = viewFactory
        self.scheduledMessage = scheduledMessage
    }

    public var body: some View {
        ScheduledMessageListItemContentView(
            viewFactory: viewFactory,
            channel: scheduledMessage.channel,
            sendAtText: L10n.ScheduledMessages.Item.sendAt(
                utils.scheduledMessagesConfig.dateFormatter.formatAbsolute(scheduledMessage.scheduledAt)
            ),
            channelName: scheduledMessage.channelName(currentUserId: chatClient.currentUserId),
            previewIcon: MessageAttachmentPreviewResolver(message: scheduledMessage.message).previewIcon
                .map(utils.messageAttachmentPreviewIconProvider.image(for:)),
            previewText: scheduledMessage.previewText,
            status: status
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ScheduledMessageListItem")
    }

    private var status: ScheduledMessageListItemStatus? {
        if scheduledMessage.status == .failed {
            .failed(utils.scheduledMessagesConfig.failureFormatter.format(scheduledMessage.failure))
        } else if scheduledMessage.status == .sending {
            .inProgress(L10n.ScheduledMessages.Item.sending)
        } else if scheduledMessage.isUploadingAttachments {
            .inProgress(L10n.ScheduledMessages.Item.uploading)
        } else if scheduledMessage.quotesDeletedMessage {
            .failed(L10n.ScheduledMessages.Item.quoteDeleted)
        } else {
            nil
        }
    }
}

enum ScheduledMessageListItemStatus {
    case failed(String)
    case inProgress(String)
}
