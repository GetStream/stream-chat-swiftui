//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat

/// A view model that provides display data for an edited message.
@MainActor
open class EditedMessageViewModel {
    // MARK: - Properties
    
    /// The edited message.
    private let message: ChatMessage
    private let isScheduled: Bool

    /// The resolved attachment preview data.
    private lazy var attachmentPreviewResolver: MessageAttachmentPreviewResolver = {
        MessageAttachmentPreviewResolver(message: message)
    }()

    // MARK: - Init
    
    /// Creates a new edited message view model.
    /// - Parameter message: The message being edited.
    public init(message: ChatMessage) {
        self.message = message
        isScheduled = false
    }

    /// Creates a new edited message view model for a scheduled message.
    /// - Parameter scheduledMessage: The message of the scheduled message being edited.
    public init(scheduledMessage: ChatMessage) {
        message = scheduledMessage
        isScheduled = true
    }
    
    // MARK: - Display Properties
    
    /// The title text displayed at the top.
    open var title: String {
        isScheduled ? L10n.Composer.Title.editScheduled : L10n.Composer.Title.edit
    }

    /// The subtitle text to display (message preview or attachment description).
    open var subtitle: String {
        // If there's text content, use it.
        if !messageText.isEmpty {
            return messageText
        }

        // Otherwise, use the attachment preview description.
        return attachmentPreviewResolver.previewDescription ?? messageText
    }
    
    /// The icon for the subtitle, if applicable.
    /// Returns nil if no icon should be shown.
    open var subtitleIcon: MessageAttachmentPreviewIcon? {
        attachmentPreviewResolver.previewIcon
    }
    
    /// The thumbnail for the attachment preview, if available.
    open var thumbnail: MessageAttachmentPreviewThumbnail? {
        attachmentPreviewResolver.previewThumbnail
    }

    // MARK: - Private Helpers
    
    private var messageText: String {
        message.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
