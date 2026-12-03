//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat
import SwiftUI

// MARK: - Composer View Options

/// Options for creating the message composer view.
public final class MessageComposerViewTypeOptions: Sendable {
    /// The channel controller for the composer.
    public let channelController: ChatChannelController
    /// The message controller for editing messages.
    public let messageController: ChatMessageController?
    /// Binding to the quoted message.
    public let quotedMessage: Binding<ChatMessage?>
    /// Binding to the edited message.
    public let editedMessage: Binding<ChatMessage?>
    /// Binding to the edited scheduled message. The composer clears it when the edit ends.
    ///
    /// A custom composer has to pass it to `MessageComposerView`. Otherwise editing from the scheduled message list
    /// opens a composer which sends the message right away.
    public let editedScheduledMessage: Binding<ScheduledMessage?>
    /// Callback invoked before a message is sent.
    public let willSendMessage: @MainActor () -> Void
    
    public init(
        channelController: ChatChannelController,
        messageController: ChatMessageController?,
        quotedMessage: Binding<ChatMessage?>,
        editedMessage: Binding<ChatMessage?>,
        editedScheduledMessage: Binding<ScheduledMessage?> = .constant(nil),
        willSendMessage: @escaping @MainActor () -> Void
    ) {
        self.channelController = channelController
        self.messageController = messageController
        self.quotedMessage = quotedMessage
        self.editedMessage = editedMessage
        self.editedScheduledMessage = editedScheduledMessage
        self.willSendMessage = willSendMessage
    }
}

// MARK: - Composer Input Options

/// Options for creating the leading composer view.
public final class LeadingComposerViewOptions: Sendable {
    /// Binding to the picker type state.
    public let state: Binding<PickerTypeState>
    /// The channel configuration.
    public let channelConfig: ChannelConfig?
    /// Whether an instant command (e.g. /giphy, /mute) is currently active.
    public let isCommandActive: Bool
    
    public init(
        state: Binding<PickerTypeState>,
        channelConfig: ChannelConfig?,
        isCommandActive: Bool = false
    ) {
        self.state = state
        self.channelConfig = channelConfig
        self.isCommandActive = isCommandActive
    }
}

/// Options for creating the composer input view.
public final class ComposerInputViewOptions: @unchecked Sendable {
    /// The channel controller.
    public let channelController: ChatChannelController
    /// Binding to the text input.
    public let text: Binding<String>
    /// Binding to the selected range location.
    public let selectedRangeLocation: Binding<Int>
    /// Binding to the current command.
    public let command: Binding<ComposerCommand?>
    /// Binding to the recording state.
    public let recordingState: Binding<VoiceRecordingState>
    /// Binding to the current gesture location during active recording.
    public let recordingGestureLocation: Binding<CGPoint>
    /// The composer assets (images + files in insertion order).
    public let composerAssets: [ComposerAsset]
    /// The added custom attachments.
    public let addedCustomAttachments: [CustomAttachment]
    /// The added voice recordings.
    public let addedVoiceRecordings: [AddedVoiceRecording]
    /// Binding to the quoted message.
    public let quotedMessage: Binding<ChatMessage?>
    /// Binding to the edited message.
    public let editedMessage: Binding<ChatMessage?>
    /// A Boolean value indicating whether the edited message is a scheduled message.
    public let editingScheduledMessage: Bool
    /// The maximum message length.
    public let maxMessageLength: Int?
    /// The cooldown duration in seconds.
    public let cooldownDuration: Int
    /// Whether the composer has content.
    public let hasContent: Bool
    /// Whether sending a message is enabled.
    public let canSendMessage: Bool
    /// The current audio recording info (waveform and duration).
    public let audioRecordingInfo: AudioRecordingInfo
    /// The URL for a pending audio recording available for playback.
    public let pendingAudioRecordingURL: URL?
    /// Callback when a custom attachment is tapped.
    public let onCustomAttachmentTap: @MainActor (CustomAttachment) -> Void
    /// Callback to remove an attachment by ID.
    public let removeAttachmentWithId: @MainActor (String) -> Void
    /// Sends a message.
    public let sendMessage: @MainActor () -> Void
    /// Called when an image is pasted.
    public let onImagePasted: @MainActor (UIImage) -> Void
    /// Start a recording.
    public let startRecording: @MainActor () -> Void
    /// Stop a recording.
    public let stopRecording: @MainActor () -> Void
    /// Confirm and attach the stopped recording.
    public let confirmRecording: @MainActor () -> Void
    /// Discard the current recording.
    public let discardRecording: @MainActor () -> Void
    /// Stop recording and preview the result.
    public let previewRecording: @MainActor () -> Void
    /// Shows the recording tip snackbar.
    public let showRecordingTip: @MainActor () -> Void
    /// Whether the send in channel view should be shown.
    public let sendInChannelShown: Bool
    /// Binding to whether to show reply in channel.
    public let showReplyInChannel: Binding<Bool>
    /// Called when the send message button is long pressed. When `nil`, the button has no long press.
    public let onSendMessageLongPress: (@MainActor () -> Void)?
    
    public init(
        channelController: ChatChannelController,
        text: Binding<String>,
        selectedRangeLocation: Binding<Int>,
        command: Binding<ComposerCommand?>,
        recordingState: Binding<VoiceRecordingState>,
        recordingGestureLocation: Binding<CGPoint>,
        composerAssets: [ComposerAsset],
        addedCustomAttachments: [CustomAttachment],
        addedVoiceRecordings: [AddedVoiceRecording],
        quotedMessage: Binding<ChatMessage?>,
        editedMessage: Binding<ChatMessage?>,
        maxMessageLength: Int?,
        cooldownDuration: Int,
        hasContent: Bool,
        canSendMessage: Bool,
        audioRecordingInfo: AudioRecordingInfo,
        pendingAudioRecordingURL: URL?,
        onCustomAttachmentTap: @escaping @MainActor (CustomAttachment) -> Void,
        removeAttachmentWithId: @escaping @MainActor (String) -> Void,
        sendMessage: @escaping @MainActor () -> Void,
        onImagePasted: @escaping @MainActor (UIImage) -> Void,
        startRecording: @escaping @MainActor () -> Void,
        stopRecording: @escaping @MainActor () -> Void,
        confirmRecording: @escaping @MainActor () -> Void,
        discardRecording: @escaping @MainActor () -> Void,
        previewRecording: @escaping @MainActor () -> Void,
        showRecordingTip: @escaping @MainActor () -> Void,
        sendInChannelShown: Bool,
        showReplyInChannel: Binding<Bool>,
        onSendMessageLongPress: (@MainActor () -> Void)? = nil,
        editingScheduledMessage: Bool = false
    ) {
        self.channelController = channelController
        self.text = text
        self.selectedRangeLocation = selectedRangeLocation
        self.command = command
        self.recordingState = recordingState
        self.recordingGestureLocation = recordingGestureLocation
        self.composerAssets = composerAssets
        self.addedCustomAttachments = addedCustomAttachments
        self.addedVoiceRecordings = addedVoiceRecordings
        self.quotedMessage = quotedMessage
        self.editedMessage = editedMessage
        self.maxMessageLength = maxMessageLength
        self.cooldownDuration = cooldownDuration
        self.hasContent = hasContent
        self.canSendMessage = canSendMessage
        self.audioRecordingInfo = audioRecordingInfo
        self.pendingAudioRecordingURL = pendingAudioRecordingURL
        self.onCustomAttachmentTap = onCustomAttachmentTap
        self.removeAttachmentWithId = removeAttachmentWithId
        self.sendMessage = sendMessage
        self.onImagePasted = onImagePasted
        self.startRecording = startRecording
        self.stopRecording = stopRecording
        self.confirmRecording = confirmRecording
        self.discardRecording = discardRecording
        self.previewRecording = previewRecording
        self.showRecordingTip = showRecordingTip
        self.sendInChannelShown = sendInChannelShown
        self.showReplyInChannel = showReplyInChannel
        self.onSendMessageLongPress = onSendMessageLongPress
        self.editingScheduledMessage = editingScheduledMessage
    }
}

/// Options for creating the composer text input view.
public final class ComposerTextInputViewOptions: Sendable {
    /// Binding to the text input.
    public let text: Binding<String>
    /// Binding to the height of the input.
    public let height: Binding<CGFloat>
    /// Binding to the selected range location.
    public let selectedRangeLocation: Binding<Int>
    /// The placeholder text.
    public let placeholder: String
    /// Whether the input is editable.
    public let editable: Bool
    /// The maximum message length.
    public let maxMessageLength: Int?
    /// The current height of the input.
    public let currentHeight: CGFloat
    /// Called when an image is pasted.
    public let onImagePasted: @MainActor (UIImage) -> Void
    
    public init(
        text: Binding<String>,
        height: Binding<CGFloat>,
        selectedRangeLocation: Binding<Int>,
        placeholder: String,
        editable: Bool,
        maxMessageLength: Int?,
        currentHeight: CGFloat,
        onImagePasted: @escaping @MainActor (UIImage) -> Void
    ) {
        self.text = text
        self.height = height
        self.selectedRangeLocation = selectedRangeLocation
        self.placeholder = placeholder
        self.editable = editable
        self.maxMessageLength = maxMessageLength
        self.currentHeight = currentHeight
        self.onImagePasted = onImagePasted
    }
}

/// Options for creating the composer input trailing view.
public final class ComposerInputTrailingViewOptions: @unchecked Sendable {
    /// Binding to the text input.
    @Binding public var text: String
    /// Binding to the recording state.
    @Binding public var recordingState: VoiceRecordingState
    /// Binding for the composer command.
    @Binding public var composerCommand: ComposerCommand?
    /// The current composer's input view state.
    public let composerInputState: MessageComposerInputState
    /// The closure for starting a recording.
    public let startRecording: @MainActor () -> Void
    /// The closure for stopping a recording.
    public let stopRecording: @MainActor () -> Void
    /// The closure for showing the recording tip snackbar.
    public let showRecordingTip: @MainActor () -> Void
    /// The closure for sending a message.
    public let sendMessage: @MainActor () -> Void
    /// Called when the send message button is long pressed. When `nil`, the button has no long press.
    public let onSendMessageLongPress: (@MainActor () -> Void)?

    public init(
        text: Binding<String>,
        recordingState: Binding<VoiceRecordingState>,
        composerCommand: Binding<ComposerCommand?>,
        composerInputState: MessageComposerInputState,
        startRecording: @escaping @MainActor () -> Void,
        stopRecording: @escaping @MainActor () -> Void,
        showRecordingTip: @escaping @MainActor () -> Void,
        sendMessage: @escaping @MainActor () -> Void,
        onSendMessageLongPress: (@MainActor () -> Void)? = nil
    ) {
        _text = text
        _recordingState = recordingState
        _composerCommand = composerCommand
        self.composerInputState = composerInputState
        self.startRecording = startRecording
        self.stopRecording = stopRecording
        self.showRecordingTip = showRecordingTip
        self.sendMessage = sendMessage
        self.onSendMessageLongPress = onSendMessageLongPress
    }
}

/// Options for creating the trailing composer view.
public final class TrailingComposerViewOptions: Sendable {
    /// Whether the composer is enabled.
    public let enabled: Bool
    /// The cooldown duration in seconds.
    public let cooldownDuration: Int
    /// Callback when the trailing view is tapped.
    public let onTap: @MainActor () -> Void
    
    public init(enabled: Bool, cooldownDuration: Int, onTap: @escaping @MainActor () -> Void) {
        self.enabled = enabled
        self.cooldownDuration = cooldownDuration
        self.onTap = onTap
    }
}

public final class SendMessageButtonOptions: Sendable {
    /// Whether the send message button is enabled.
    public let enabled: Bool
    /// Callback when the button is tapped.
    public let onTap: @MainActor @Sendable () -> Void
    /// Callback when the button is long pressed. When `nil`, the button has no long press.
    public let onLongPress: (@MainActor @Sendable () -> Void)?

    public init(
        enabled: Bool,
        onTap: @escaping @MainActor @Sendable () -> Void,
        onLongPress: (@MainActor @Sendable () -> Void)? = nil
    ) {
        self.enabled = enabled
        self.onTap = onTap
        self.onLongPress = onLongPress
    }
}

// MARK: - Schedule Message Options

/// Options for getting the supported scheduled message composer actions.
public final class SupportedScheduledMessageComposerActionsOptions: Sendable {
    /// The channel the message is scheduled in.
    public let channel: ChatChannel
    /// Schedules the message at the given date.
    public let onSchedule: @MainActor (Date) -> Void
    /// Shows the view for picking a custom time.
    public let onCustomTime: @MainActor () -> Void

    public init(
        channel: ChatChannel,
        onSchedule: @escaping @MainActor (Date) -> Void,
        onCustomTime: @escaping @MainActor () -> Void
    ) {
        self.channel = channel
        self.onSchedule = onSchedule
        self.onCustomTime = onCustomTime
    }
}

/// Options for creating the scheduled message composer actions view.
public final class ScheduledMessageComposerActionsViewOptions: Sendable {
    /// The channel the message is scheduled in.
    public let channel: ChatChannel
    /// The limit of scheduled messages that was reached. When `nil`, a message can be scheduled.
    public let reachedLimit: Int?
    /// Schedules the message at the given date.
    public let onSchedule: @MainActor (Date) -> Void
    /// Shows the view for picking a custom time.
    public let onCustomTime: @MainActor () -> Void
    /// Dismisses the view.
    public let onDismiss: @MainActor () -> Void

    public init(
        channel: ChatChannel,
        reachedLimit: Int?,
        onSchedule: @escaping @MainActor (Date) -> Void,
        onCustomTime: @escaping @MainActor () -> Void,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.channel = channel
        self.reachedLimit = reachedLimit
        self.onSchedule = onSchedule
        self.onCustomTime = onCustomTime
        self.onDismiss = onDismiss
    }
}

/// The preview of the message shown in the scheduled message custom time view.
public struct ScheduledMessagePreview: Sendable {
    /// The title, for example "Message to General".
    public let title: String
    /// The text of the message, or a description of its attachments.
    public let subtitle: String
    /// The icon in front of the subtitle, which tells the type of the attachments.
    public let icon: MessageAttachmentPreviewIcon?
    /// The thumbnail of the attachment.
    public let thumbnail: MessageAttachmentPreviewThumbnail?

    public init(
        title: String,
        subtitle: String,
        icon: MessageAttachmentPreviewIcon? = nil,
        thumbnail: MessageAttachmentPreviewThumbnail? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.thumbnail = thumbnail
    }
}

/// Options for creating the scheduled message custom time view.
public final class ScheduledMessageCustomTimeViewOptions: Sendable {
    /// The controller of the channel the message is scheduled in, which checks the message for scheduling at the
    /// picked time.
    public let channelController: ChatChannelController
    /// How many scheduled messages the current user has, and the limits of the app.
    public let usage: ScheduledMessagesUsage?
    /// The preview of the message.
    public let preview: ScheduledMessagePreview
    /// The scheduled message to reschedule. When `nil`, a new message is scheduled.
    public let scheduledMessage: ScheduledMessage?
    /// The text of the message, which can't be a slash command. `nil` checks the text and the quote of
    /// `scheduledMessage`, and nothing for a new message.
    public let text: String?
    /// The quoted message, which can't be deleted. `nil` isn't checked.
    public let quotedMessageId: MessageId?
    /// Schedules the message at the given date and dismisses the view, without waiting for the server.
    public let onSchedule: @MainActor (Date) -> Void
    /// Dismisses the view.
    public let onDismiss: @MainActor () -> Void

    public init(
        channelController: ChatChannelController,
        usage: ScheduledMessagesUsage?,
        preview: ScheduledMessagePreview,
        scheduledMessage: ScheduledMessage? = nil,
        text: String? = nil,
        quotedMessageId: MessageId? = nil,
        onSchedule: @escaping @MainActor (Date) -> Void,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.channelController = channelController
        self.usage = usage
        self.preview = preview
        self.scheduledMessage = scheduledMessage
        self.text = text
        self.quotedMessageId = quotedMessageId
        self.onSchedule = onSchedule
        self.onDismiss = onDismiss
    }
}

/// Options for creating the scheduled messages banner above the composer.
public final class ScheduledMessagesBannerViewOptions: Sendable {
    /// The scheduled messages of the channel, or of the thread when the composer is in a thread.
    public let scheduledMessages: [ScheduledMessage]
    /// The number of pending scheduled messages of the current user in the whole channel.
    public let channelCount: Int
    /// The number of pending scheduled messages the app allows in a channel, `nil` without a limit.
    public let channelLimit: Int?
    /// The edited scheduled message quotes a message which was deleted. The banner offers to remove the quote.
    public let quoteDeleted: Bool
    /// Opens the scheduled message list, or removes the quote when `quoteDeleted` is set.
    public let onTap: @MainActor () -> Void

    public init(
        scheduledMessages: [ScheduledMessage],
        channelCount: Int,
        channelLimit: Int?,
        quoteDeleted: Bool = false,
        onTap: @escaping @MainActor () -> Void
    ) {
        self.scheduledMessages = scheduledMessages
        self.channelCount = channelCount
        self.channelLimit = channelLimit
        self.quoteDeleted = quoteDeleted
        self.onTap = onTap
    }
}

public final class ConfirmEditButtonOptions: Sendable {
    /// Whether the confirm edit button is enabled.
    public let enabled: Bool
    /// Callback when the button is tapped.
    public let onTap: @MainActor @Sendable () -> Void
    /// Custom VoiceOver label, used to override the default "Edit Message"
    /// when the same button confirms a different action (e.g. submitting an
    /// instant command like `/giphy`).
    public let accessibilityLabel: String?

    public init(
        enabled: Bool,
        onTap: @escaping @MainActor @Sendable () -> Void,
        accessibilityLabel: String? = nil
    ) {
        self.enabled = enabled
        self.onTap = onTap
        self.accessibilityLabel = accessibilityLabel
    }
}

// MARK: - Composer Recording Options

/// Options for creating the unified voice recording input view.
public final class ComposerVoiceRecordingInputViewOptions: @unchecked Sendable {
    public let recordingState: VoiceRecordingState
    public let audioRecordingInfo: AudioRecordingInfo
    public let pendingAudioRecordingURL: URL?
    public let gestureLocation: CGPoint
    public let stopRecording: @MainActor () -> Void
    public let confirmRecording: @MainActor () -> Void
    public let discardRecording: @MainActor () -> Void
    public let previewRecording: @MainActor () -> Void

    public init(
        recordingState: VoiceRecordingState,
        audioRecordingInfo: AudioRecordingInfo,
        pendingAudioRecordingURL: URL?,
        gestureLocation: CGPoint,
        stopRecording: @escaping @MainActor () -> Void,
        confirmRecording: @escaping @MainActor () -> Void,
        discardRecording: @escaping @MainActor () -> Void,
        previewRecording: @escaping @MainActor () -> Void
    ) {
        self.recordingState = recordingState
        self.audioRecordingInfo = audioRecordingInfo
        self.pendingAudioRecordingURL = pendingAudioRecordingURL
        self.gestureLocation = gestureLocation
        self.stopRecording = stopRecording
        self.confirmRecording = confirmRecording
        self.discardRecording = discardRecording
        self.previewRecording = previewRecording
    }
}

// MARK: - Suggestions Options

/// Options for creating the suggestions container view.
public final class SuggestionsContainerViewOptions: @unchecked Sendable {
    /// The suggestions.
    public let suggestions: [String: Any]
    /// Callback to handle a suggestion selection.
    public let handleCommand: @MainActor ([String: Any]) -> Void
    
    public init(suggestions: [String: Any], handleCommand: @escaping @MainActor ([String: Any]) -> Void) {
        self.suggestions = suggestions
        self.handleCommand = handleCommand
    }
}

// MARK: - Quoted Message Options

/// Options for creating the quoted message view.
public final class ComposerQuotedMessageViewOptions: Sendable {
    /// The quoted message to display.
    public let quotedMessage: ChatMessage
    /// The callback when the quoted message view is dismissed.
    public let onDismiss: @MainActor () -> Void

    public init(
        quotedMessage: ChatMessage,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.quotedMessage = quotedMessage
        self.onDismiss = onDismiss
    }
}

/// Options for creating the base quoted message view.
public final class QuotedMessageViewOptions: Sendable {
    /// The quoted message to display.
    public let quotedMessage: ChatMessage
    /// Whether the view should use outgoing style.
    public let outgoing: Bool
    /// The padding to apply around the quoted message view.
    public let padding: EdgeInsets?
    
    public init(
        quotedMessage: ChatMessage,
        outgoing: Bool,
        padding: EdgeInsets? = nil
    ) {
        self.quotedMessage = quotedMessage
        self.outgoing = outgoing
        self.padding = padding
    }
}

/// Options for creating the chat quoted message view (message list container).
public final class ChatQuotedMessageViewOptions: Sendable {
    /// The quoted message to display.
    public let quotedMessage: ChatMessage
    /// The parent message which is quoting another message.
    public let parentMessage: ChatMessage
    /// The available width for the quoted message view.
    public let availableWidth: CGFloat?
    /// Binding to the currently scrolled message ID.
    public let scrolledId: Binding<String?>
    
    public init(
        quotedMessage: ChatMessage,
        parentMessage: ChatMessage,
        availableWidth: CGFloat? = nil,
        scrolledId: Binding<String?>
    ) {
        self.quotedMessage = quotedMessage
        self.parentMessage = parentMessage
        self.availableWidth = availableWidth
        self.scrolledId = scrolledId
    }
}

/// Options for creating the message attachment preview view.
public final class MessageAttachmentPreviewViewOptions: Sendable {
    /// The thumbnail to display in the attachment preview.
    public let thumbnail: MessageAttachmentPreviewThumbnail?

    /// Creates new options for the message attachment preview view.
    /// - Parameter thumbnail: The thumbnail to display.
    public init(thumbnail: MessageAttachmentPreviewThumbnail?) {
        self.thumbnail = thumbnail
    }
}

/// Options for creating the edited message header view.
public final class EditedMessageHeaderViewOptions: Sendable {
    /// Binding to the edited message.
    public let editedMessage: Binding<ChatMessage?>
    
    public init(editedMessage: Binding<ChatMessage?>) {
        self.editedMessage = editedMessage
    }
}

/// Options for creating the composer edited message view.
public final class ComposerEditedMessageViewOptions: Sendable {
    /// The edited message to display.
    public let editedMessage: ChatMessage
    /// A Boolean value indicating whether the edited message is a scheduled message.
    public let scheduled: Bool
    /// The callback when the edited message view is dismissed.
    public let onDismiss: @MainActor () -> Void

    public init(
        editedMessage: ChatMessage,
        scheduled: Bool = false,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.editedMessage = editedMessage
        self.scheduled = scheduled
        self.onDismiss = onDismiss
    }
}

/// Options for creating the message attachment preview icon view.
public final class MessageAttachmentPreviewIconViewOptions: Sendable {
    /// The icon type to display.
    public let icon: MessageAttachmentPreviewIcon

    public init(
        icon: MessageAttachmentPreviewIcon
    ) {
        self.icon = icon
    }
}

// MARK: - Poll Options

/// Options for creating the poll attachment picker view.
public final class AttachmentPollPickerViewOptions: Sendable {
    /// The channel controller for the poll.
    public let channelController: ChatChannelController
    /// The message controller for editing messages.
    public let messageController: ChatMessageController?

    public init(channelController: ChatChannelController, messageController: ChatMessageController?) {
        self.channelController = channelController
        self.messageController = messageController
    }
}

/// Options for creating the poll view.
public final class PollViewOptions: Sendable {
    /// The message containing the poll.
    public let message: ChatMessage
    /// The poll data.
    public let poll: Poll
    /// Whether this is the first message in a group.
    public let isFirst: Bool
    /// The available width for the poll view.
    public let availableWidth: CGFloat
    /// The language to show the poll texts in, when they have a translation to it.
    /// If `nil`, the original texts are shown.
    public let translationLanguage: TranslationLanguage?

    public init(
        message: ChatMessage,
        poll: Poll,
        isFirst: Bool,
        availableWidth: CGFloat,
        translationLanguage: TranslationLanguage? = nil
    ) {
        self.message = message
        self.poll = poll
        self.isFirst = isFirst
        self.availableWidth = availableWidth
        self.translationLanguage = translationLanguage
    }
}
