//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat

extension ScheduledMessage {
    var isUploadingAttachments: Bool {
        status == .preparingToSchedule && message.allAttachments.contains { attachment in
            switch attachment.uploadingState?.state {
            case .pendingUpload, .uploading:
                true
            default:
                false
            }
        }
    }

    var isChannelDeleted: Bool {
        if case let .serverFailedPublishing(failure) = failure {
            failure.reason == .channelDeleted
        } else {
            false
        }
    }

    // The server can't change a message it failed to send, so it is scheduled again as a new message.
    var needsNewScheduledMessage: Bool {
        switch failure {
        case .serverFailedPublishing:
            true
        case let .serverRejectedScheduling(rejection):
            rejection.reason == .scheduledMessageNotEditable
        default:
            false
        }
    }

    // The server refuses to send a message which quotes a deleted message. The quoted message is only known when it is
    // stored locally.
    var quotesDeletedMessage: Bool {
        message.quotedMessage?.deletedAt != nil
    }

    @MainActor var contentText: String {
        let text = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? MessageAttachmentPreviewResolver(message: message).previewDescription ?? "" : text
    }

    @MainActor var previewText: String {
        if message.parentMessageId != nil {
            return L10n.ScheduledMessages.Item.threadReply(contentText)
        }
        if let author = message.quotedMessage?.author {
            return L10n.ScheduledMessages.Item.replyTo(author.name ?? author.id, contentText)
        }
        return contentText
    }

    var attachmentNames: [String] {
        message.fileAttachments.compactMap(\.payload.title)
            + message.imageAttachments.compactMap(\.payload.title)
            + message.videoAttachments.compactMap(\.payload.title)
    }

    @MainActor func channelName(currentUserId: UserId?) -> String {
        InjectedValues[\.utils].channelNameFormatter.format(channel: channel, forCurrentUserId: currentUserId) ?? channel.id
    }
}
