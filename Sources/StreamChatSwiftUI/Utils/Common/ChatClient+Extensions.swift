//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat

extension ChatClient {
    /// The maximum attachment size for the file URL.
    ///
    /// The max attachment size can be set from the Stream's Dashboard App Settings.
    /// Falls back to the value configured in ``ComposerConfig/maxAttachmentSize``.
    ///
    /// - Parameters:
    ///   - fileURL: The file URL of the attachment.
    ///   - fallbackSize: The fallback size when the server doesn't provide one.
    /// - Returns: The maximum allowed size for the attachment in bytes.
    func maxAttachmentSize(for fileURL: URL, fallbackSize: Int64) -> Int64 {
        let attachmentType = AttachmentType(fileExtension: fileURL.pathExtension)
        let maxAttachmentSize = switch attachmentType {
        case .image:
            appSettings?.imageUploadConfig.sizeLimit
        default:
            appSettings?.fileUploadConfig.sizeLimit
        }
        if let maxAttachmentSize, maxAttachmentSize > 0 {
            return Int64(maxAttachmentSize)
        } else {
            return fallbackSize
        }
    }

    func directMessageChannelController(
        with userId: UserId,
        team: TeamId? = nil,
        createsChannelOnFirstMessage: Bool = false
    ) -> ChatChannelController? {
        guard let currentUserId else { return nil }
        return try? channelController(
            createDirectMessageChannelWith: [currentUserId, userId],
            team: team,
            extraData: [:],
            createsChannelOnFirstMessage: createsChannelOnFirstMessage
        )
    }
}
