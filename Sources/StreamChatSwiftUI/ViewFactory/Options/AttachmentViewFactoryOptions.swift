//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import Photos
import StreamChat
import SwiftUI

// MARK: - Image Attachment Options

/// Options for creating the image attachment view.
public final class ImageAttachmentViewOptions: Sendable {
    /// The message containing the image attachment.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>

    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

// MARK: - Giphy Attachment Options

/// Options for creating the giphy attachment view.
public final class GiphyAttachmentViewOptions: Sendable {
    /// The message containing the giphy attachment.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>
    
    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

/// Options for creating the giphy badge view.
public final class GiphyBadgeViewTypeOptions: Sendable {
    /// The message containing the giphy attachment.
    public let message: ChatMessage
    /// The available width for the badge.
    public let availableWidth: CGFloat
    
    public init(message: ChatMessage, availableWidth: CGFloat) {
        self.message = message
        self.availableWidth = availableWidth
    }
}

// MARK: - Link Attachment Options

/// Options for creating the link attachment view.
public final class LinkAttachmentViewOptions: Sendable {
    /// The message containing the link attachment.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>
    
    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

// MARK: - File Attachment Options

/// Options for creating the file attachment view.
public final class FileAttachmentViewOptions: Sendable {
    /// The message containing the file attachment.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>
    
    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

// MARK: - Video Attachment Options

/// Options for creating the video attachment view.
public final class VideoAttachmentViewOptions: Sendable {
    /// The message containing the video attachment.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>

    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

// MARK: - Voice Recording Options

/// Options for creating the voice recording view.
public final class VoiceRecordingViewOptions: Sendable {
    /// The message containing the voice recording.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>
    /// The channel of the message, used to check if the current user can request transcripts.
    ///
    /// Transcripts can't be requested when it is `nil`.
    public let channel: ChatChannel?
    
    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>,
        channel: ChatChannel? = nil
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
        self.channel = channel
    }
}

// MARK: - Voice Recording Transcript Options

/// Options for creating the voice recording transcript view.
public final class VoiceRecordingTranscriptViewOptions: Sendable {
    /// The message containing the voice recording.
    public let message: ChatMessage
    /// The voice recording the transcript belongs to.
    ///
    /// Its transcript is `attachment.payload.voiceTranscript`, `nil` when it has none yet and one can be requested.
    public let attachment: ChatMessageVoiceRecordingAttachment
    /// The channel of the message.
    public let channel: ChatChannel?

    public init(
        message: ChatMessage,
        attachment: ChatMessageVoiceRecordingAttachment,
        channel: ChatChannel? = nil
    ) {
        self.message = message
        self.attachment = attachment
        self.channel = channel
    }
}

// MARK: - Audio Attachment Options

/// Options for creating the audio attachment view.
public final class AudioAttachmentViewOptions: Sendable {
    /// The message containing the audio attachment.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>

    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

// MARK: - Message Attachments Options

/// Options for creating the message attachments view.
public final class MessageAttachmentsViewOptions: Sendable {
    /// The message containing the attachments.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachments.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>
    /// The translation language to apply, or `nil` to show the original text.
    public let translationLanguage: TranslationLanguage?
    /// The channel of the message, used by attachments that depend on the current user's capabilities.
    public let channel: ChatChannel?

    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>,
        translationLanguage: TranslationLanguage?,
        channel: ChatChannel? = nil
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
        self.translationLanguage = translationLanguage
        self.channel = channel
    }
}

// MARK: - Custom Attachment Options

/// Options for creating the custom attachment view.
public final class CustomAttachmentViewTypeOptions: Sendable {
    /// The message containing the custom attachment.
    public let message: ChatMessage
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the attachment.
    public let availableWidth: CGFloat
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>
    
    public init(
        message: ChatMessage,
        isFirst: Bool,
        availableWidth: CGFloat,
        scrolledId: Binding<String?>
    ) {
        self.message = message
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

/// Options for creating the custom attachment picker view.
public final class CustomAttachmentPickerViewOptions: Sendable {
    /// The added custom attachments.
    public let addedCustomAttachments: [CustomAttachment]
    /// Callback when a custom attachment is tapped.
    public let onCustomAttachmentTap: @MainActor (CustomAttachment) -> Void
    
    public init(
        addedCustomAttachments: [CustomAttachment],
        onCustomAttachmentTap: @escaping @MainActor (CustomAttachment) -> Void
    ) {
        self.addedCustomAttachments = addedCustomAttachments
        self.onCustomAttachmentTap = onCustomAttachmentTap
    }
}

/// Options for creating the custom attachment preview view.
public final class CustomAttachmentPreviewViewOptions: Sendable {
    /// The added custom attachments.
    public let addedCustomAttachments: [CustomAttachment]
    /// Callback when a custom attachment is tapped.
    public let onCustomAttachmentTap: @MainActor (CustomAttachment) -> Void
    
    public init(
        addedCustomAttachments: [CustomAttachment],
        onCustomAttachmentTap: @escaping @MainActor (CustomAttachment) -> Void
    ) {
        self.addedCustomAttachments = addedCustomAttachments
        self.onCustomAttachmentTap = onCustomAttachmentTap
    }
}

// MARK: - Gallery Options

/// Options for creating the gallery view.
public final class MediaViewerOptions: Sendable {
    /// The media attachments to display.
    public let mediaAttachments: [MediaAttachment]
    /// The message containing the attachments.
    public let message: ChatMessage
    /// Binding to whether the gallery is shown.
    public let isShown: Binding<Bool>
    /// Additional options for the media views.
    public let options: MediaViewsOptions
    
    public init(
        mediaAttachments: [MediaAttachment],
        message: ChatMessage,
        isShown: Binding<Bool>,
        options: MediaViewsOptions
    ) {
        self.mediaAttachments = mediaAttachments
        self.message = message
        self.isShown = isShown
        self.options = options
    }
}

/// Options for creating the media viewer toolbar modifier.
public final class MediaViewerToolbarModifierOptions: Sendable {
    /// The title to display in the toolbar (e.g. author name).
    public let title: String
    /// The subtitle to display in the toolbar (e.g. date).
    public let subtitle: String
    /// Binding that controls whether the media viewer is shown.
    public let isShown: Binding<Bool>

    public init(title: String, subtitle: String, isShown: Binding<Bool>) {
        self.title = title
        self.subtitle = subtitle
        self.isShown = isShown
    }
}

/// Options for creating the media viewer footer view.
public final class MediaViewerFooterViewOptions: Sendable {
    /// The content available for sharing (e.g. loaded images).
    public let shareContent: [UIImage]
    /// URL to share when ``shareContent`` is empty (e.g. video attachments, or an image still loading).
    public let shareFallbackURL: URL?
    /// The currently selected media index (zero-based).
    public let selected: Int
    /// The total number of media attachments.
    public let totalCount: Int
    /// Binding that controls whether the grid sheet is shown.
    public let gridShown: Binding<Bool>

    public init(
        shareContent: [UIImage],
        shareFallbackURL: URL? = nil,
        selected: Int,
        totalCount: Int,
        gridShown: Binding<Bool>
    ) {
        self.shareContent = shareContent
        self.shareFallbackURL = shareFallbackURL
        self.selected = selected
        self.totalCount = totalCount
        self.gridShown = gridShown
    }
}

// MARK: - Attachment Picker Options

/// Options for creating the attachment picker view.
public final class AttachmentPickerViewOptions: Sendable {
    /// Binding to the attachment picker state.
    public let attachmentPickerState: Binding<AttachmentPickerState>
    /// Binding to whether the file picker is shown.
    public let filePickerShown: Binding<Bool>
    /// Binding to whether the camera picker is shown.
    public let cameraPickerShown: Binding<Bool>
    /// Callback invoked with the URLs of newly picked files.
    public let onFilesPicked: @MainActor ([URL]) -> Void
    /// Callback when the picker state changes.
    public let onPickerStateChange: @MainActor (AttachmentPickerState) -> Void
    /// The photo library assets.
    public let photoLibraryAssets: PHFetchResult<PHAsset>?
    /// Callback when an asset is tapped.
    public let onAssetTap: @MainActor (AddedAsset) -> Void
    /// Callback when a custom attachment is tapped.
    public let onCustomAttachmentTap: @MainActor (CustomAttachment) -> Void
    /// Function to check if an asset is selected.
    public let isAssetSelected: @MainActor (String) -> Bool
    /// The added custom attachments.
    public let addedCustomAttachments: [CustomAttachment]
    /// Callback when a camera image is added.
    public let cameraImageAdded: @MainActor (AddedAsset) -> Void
    /// Callback to ask for assets access permissions.
    public let askForAssetsAccessPermissions: @MainActor () -> Void
    /// Whether the picker is displayed.
    public let isDisplayed: Bool
    /// The height of the picker.
    public let height: CGFloat
    /// The popup height of the picker.
    public let popupHeight: CGFloat
    /// Snapshot of the currently selected asset identifiers.
    public let selectedAssetIds: [String]?
    /// The channel controller.
    public let channelController: ChatChannelController
    /// An optional message controller.
    public let messageController: ChatMessageController?
    /// Whether a poll can be sent.
    public let canSendPoll: Bool
    /// Whether attachments can be added.
    public let canCreateAttachment: Bool
    /// The available instant commands.
    public let instantCommands: [CommandHandler]
    /// Callback when a command is selected.
    public let onCommandSelected: @MainActor (ComposerCommand) -> Void
    
    public init(
        attachmentPickerState: Binding<AttachmentPickerState>,
        filePickerShown: Binding<Bool>,
        cameraPickerShown: Binding<Bool>,
        onFilesPicked: @escaping @MainActor ([URL]) -> Void,
        onPickerStateChange: @escaping @MainActor (AttachmentPickerState) -> Void,
        photoLibraryAssets: PHFetchResult<PHAsset>?,
        onAssetTap: @escaping @MainActor (AddedAsset) -> Void,
        onCustomAttachmentTap: @escaping @MainActor (CustomAttachment) -> Void,
        isAssetSelected: @escaping @MainActor (String) -> Bool,
        addedCustomAttachments: [CustomAttachment],
        cameraImageAdded: @escaping @MainActor (AddedAsset) -> Void,
        askForAssetsAccessPermissions: @escaping @MainActor () -> Void,
        isDisplayed: Bool,
        height: CGFloat,
        popupHeight: CGFloat,
        selectedAssetIds: [String]? = nil,
        channelController: ChatChannelController,
        messageController: ChatMessageController?,
        canSendPoll: Bool,
        canCreateAttachment: Bool = true,
        instantCommands: [CommandHandler],
        onCommandSelected: @escaping @MainActor (ComposerCommand) -> Void
    ) {
        self.attachmentPickerState = attachmentPickerState
        self.filePickerShown = filePickerShown
        self.cameraPickerShown = cameraPickerShown
        self.onFilesPicked = onFilesPicked
        self.onPickerStateChange = onPickerStateChange
        self.photoLibraryAssets = photoLibraryAssets
        self.onAssetTap = onAssetTap
        self.onCustomAttachmentTap = onCustomAttachmentTap
        self.isAssetSelected = isAssetSelected
        self.addedCustomAttachments = addedCustomAttachments
        self.cameraImageAdded = cameraImageAdded
        self.askForAssetsAccessPermissions = askForAssetsAccessPermissions
        self.isDisplayed = isDisplayed
        self.height = height
        self.popupHeight = popupHeight
        self.selectedAssetIds = selectedAssetIds
        self.channelController = channelController
        self.messageController = messageController
        self.canSendPoll = canSendPoll
        self.canCreateAttachment = canCreateAttachment
        self.instantCommands = instantCommands
        self.onCommandSelected = onCommandSelected
    }
}

/// Options for creating the attachment commands picker view.
public final class AttachmentCommandsPickerViewOptions: Sendable {
    /// The available instant commands.
    public let instantCommands: [CommandHandler]
    /// Callback when a command is selected.
    public let onCommandSelected: @MainActor (ComposerCommand) -> Void
    
    public init(
        instantCommands: [CommandHandler] = [],
        onCommandSelected: @escaping @MainActor (ComposerCommand) -> Void
    ) {
        self.instantCommands = instantCommands
        self.onCommandSelected = onCommandSelected
    }
}

/// Options for creating the attachment type picker view.
public final class AttachmentTypePickerViewOptions: Sendable {
    /// The currently selected picker state.
    public let selected: AttachmentPickerState
    /// Whether sending polls is allowed.
    public let canSendPoll: Bool
    /// Whether adding attachments is allowed.
    public let canCreateAttachment: Bool
    /// Callback when the picker state changes.
    public let onPickerStateChange: @MainActor (AttachmentPickerState) -> Void
    
    public init(
        selected: AttachmentPickerState,
        canSendPoll: Bool,
        canCreateAttachment: Bool = true,
        onPickerStateChange: @escaping @MainActor (AttachmentPickerState) -> Void
    ) {
        self.selected = selected
        self.canSendPoll = canSendPoll
        self.canCreateAttachment = canCreateAttachment
        self.onPickerStateChange = onPickerStateChange
    }
}

/// Options for creating the media attachment picker view.
public final class AttachmentMediaPickerViewOptions: Sendable {
    /// The photo library fetch result, or `nil` while still loading.
    public let photoLibraryAssets: PHFetchResult<PHAsset>?
    /// Callback when an asset is tapped.
    public let onAssetTap: @MainActor (AddedAsset) -> Void
    /// Function to check if an asset is selected.
    public let isAssetSelected: @MainActor (String) -> Bool
    /// Snapshot of the currently selected asset identifiers.
    public let selectedAssetIds: [String]?
    /// Whether the picker is currently being displayed.
    public let isDisplayed: Bool

    public init(
        photoLibraryAssets: PHFetchResult<PHAsset>?,
        onAssetTap: @escaping @MainActor (AddedAsset) -> Void,
        isAssetSelected: @escaping @MainActor (String) -> Bool,
        selectedAssetIds: [String]? = nil,
        isDisplayed: Bool = false
    ) {
        self.photoLibraryAssets = photoLibraryAssets
        self.onAssetTap = onAssetTap
        self.isAssetSelected = isAssetSelected
        self.selectedAssetIds = selectedAssetIds
        self.isDisplayed = isDisplayed
    }
}

/// Options for creating the file attachment picker view.
public final class AttachmentFilePickerViewOptions: Sendable {
    /// Binding to whether the file picker is shown.
    public let filePickerShown: Binding<Bool>
    /// Callback invoked with the URLs of newly picked files.
    public let onFilesPicked: @MainActor ([URL]) -> Void
    
    public init(
        filePickerShown: Binding<Bool>,
        onFilesPicked: @escaping @MainActor ([URL]) -> Void
    ) {
        self.filePickerShown = filePickerShown
        self.onFilesPicked = onFilesPicked
    }
}

/// Options for creating the camera attachment picker view.
public final class AttachmentCameraPickerViewOptions: Sendable {
    /// Binding to whether the camera picker is shown.
    public let cameraPickerShown: Binding<Bool>
    /// Callback when a camera image is added.
    public let cameraImageAdded: @MainActor (AddedAsset) -> Void
    
    public init(
        cameraPickerShown: Binding<Bool>,
        cameraImageAdded: @escaping @MainActor (AddedAsset) -> Void
    ) {
        self.cameraPickerShown = cameraPickerShown
        self.cameraImageAdded = cameraImageAdded
    }
}

// MARK: - Deprecated

/// Options for creating the video player header view.
@available(*, deprecated, message: "Consumed only by the deprecated `makeVideoPlayerHeaderView`; use `makeMediaViewer(options:)` for full-screen media playback. Will be removed in a future major release.")
public final class VideoPlayerHeaderViewOptions: Sendable {
    /// The title to display in the header.
    public let title: String
    /// The subtitle to display in the header.
    public let subtitle: String
    /// Binding to whether the header is shown.
    public let shown: Binding<Bool>

    public init(title: String, subtitle: String, shown: Binding<Bool>) {
        self.title = title
        self.subtitle = subtitle
        self.shown = shown
    }
}

/// Options for creating the video player footer view.
@available(*, deprecated, message: "Consumed only by the deprecated `makeVideoPlayerFooterView`; use `makeMediaViewer(options:)` for full-screen media playback. Will be removed in a future major release.")
public final class VideoPlayerFooterViewOptions: Sendable {
    /// The video attachment being played.
    public let attachment: ChatMessageVideoAttachment
    /// Binding to whether the footer is shown.
    public let shown: Binding<Bool>

    public init(attachment: ChatMessageVideoAttachment, shown: Binding<Bool>) {
        self.attachment = attachment
        self.shown = shown
    }
}
