//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import CoreGraphics
import StreamChat
import SwiftUI

/// Configuration for the message list.
@MainActor public final class MessageListConfig {
    public init(
        messageListType: MessageListType = .messaging,
        typingIndicatorPlacement: TypingIndicatorPlacement = .automatic,
        groupMessages: Bool = true,
        messageDisplayOptions: MessageDisplayOptions = MessageDisplayOptions(),
        messagePaddings: MessagePaddings = MessagePaddings(),
        dateIndicatorPlacement: DateIndicatorPlacement = .messageList,
        pageSize: Int = 25,
        messagePopoverEnabled: Bool = true,
        doubleTapOverlayEnabled: Bool = false,
        becomesFirstResponderOnOpen: Bool = false,
        resignsFirstResponderOnScrollDown: Bool = true,
        updateChannelsFromMessageList: Bool = false,
        maxTimeIntervalBetweenMessagesInGroup: TimeInterval = 60,
        cacheSizeOnChatDismiss: Int = 1024 * 1024 * 100,
        iPadSplitViewEnabled: Bool = true,
        scrollingAnchor: UnitPoint = .center,
        showNewMessagesSeparator: Bool = true,
        highlightMessageWhenJumping: Bool = true,
        handleTabBarVisibility: Bool = true,
        messageListAlignment: MessageListAlignment = .standard,
        uniqueReactionsEnabled: Bool = false,
        localLinkDetectionEnabled: Bool = true,
        isMessageEditedLabelEnabled: Bool = true,
        markdownSupportEnabled: Bool = false,
        userBlockingEnabled: Bool = true,
        bouncedMessagesAlertActionsEnabled: Bool = true,
        skipEditedMessageLabel: @escaping (ChatMessage) -> Bool = { _ in false },
        draftMessagesEnabled: Bool = true,
        hidesCommandsOverlayOnMessageListTap: Bool = true,
        hidesAttachmentsPickersOnMessageListTap: Bool = true,
        attachmentPreviewWidth: CGFloat = 256,
        videoAttachmentCachingPolicy: VideoAttachmentCachingPolicy? = nil,
        navigationBarDisplayMode: NavigationBarItem.TitleDisplayMode = .inline,
        supportedMessageActions: @escaping @MainActor (SupportedMessageActionsOptions) -> [MessageAction] = { MessageAction.defaultActions(for: $0) },
        shouldMessagesStartAtTheTop: Bool = false,
        voiceTranscriptOptions: VoiceTranscriptOptions = VoiceTranscriptOptions()
    ) {
        self.messageListType = messageListType
        self.typingIndicatorPlacement = typingIndicatorPlacement
        self.groupMessages = groupMessages
        self.messageDisplayOptions = messageDisplayOptions
        self.messagePaddings = messagePaddings
        self.dateIndicatorPlacement = dateIndicatorPlacement
        self.pageSize = pageSize
        self.messagePopoverEnabled = messagePopoverEnabled
        self.doubleTapOverlayEnabled = doubleTapOverlayEnabled
        self.becomesFirstResponderOnOpen = becomesFirstResponderOnOpen
        self.resignsFirstResponderOnScrollDown = resignsFirstResponderOnScrollDown
        self.updateChannelsFromMessageList = updateChannelsFromMessageList
        self.maxTimeIntervalBetweenMessagesInGroup = maxTimeIntervalBetweenMessagesInGroup
        self.cacheSizeOnChatDismiss = cacheSizeOnChatDismiss
        self.iPadSplitViewEnabled = iPadSplitViewEnabled
        self.scrollingAnchor = scrollingAnchor
        self.showNewMessagesSeparator = showNewMessagesSeparator
        self.highlightMessageWhenJumping = highlightMessageWhenJumping
        self.handleTabBarVisibility = handleTabBarVisibility
        self.messageListAlignment = messageListAlignment
        self.uniqueReactionsEnabled = uniqueReactionsEnabled
        self.localLinkDetectionEnabled = localLinkDetectionEnabled
        self.isMessageEditedLabelEnabled = isMessageEditedLabelEnabled
        self.markdownSupportEnabled = markdownSupportEnabled
        self.userBlockingEnabled = userBlockingEnabled
        self.bouncedMessagesAlertActionsEnabled = bouncedMessagesAlertActionsEnabled
        self.skipEditedMessageLabel = skipEditedMessageLabel
        self.draftMessagesEnabled = draftMessagesEnabled
        self.hidesCommandsOverlayOnMessageListTap = hidesCommandsOverlayOnMessageListTap
        self.hidesAttachmentsPickersOnMessageListTap = hidesAttachmentsPickersOnMessageListTap
        self.attachmentPreviewWidth = attachmentPreviewWidth
        self.videoAttachmentCachingPolicy = videoAttachmentCachingPolicy
        self.navigationBarDisplayMode = navigationBarDisplayMode
        self.supportedMessageActions = supportedMessageActions
        self.shouldMessagesStartAtTheTop = shouldMessagesStartAtTheTop
        self.voiceTranscriptOptions = voiceTranscriptOptions
    }

    public let messageListType: MessageListType
    public let typingIndicatorPlacement: TypingIndicatorPlacement
    public let groupMessages: Bool
    public let messageDisplayOptions: MessageDisplayOptions
    public let messagePaddings: MessagePaddings
    public let dateIndicatorPlacement: DateIndicatorPlacement
    public let pageSize: Int
    public let messagePopoverEnabled: Bool
    public let doubleTapOverlayEnabled: Bool
    public let becomesFirstResponderOnOpen: Bool
    public let resignsFirstResponderOnScrollDown: Bool
    public let updateChannelsFromMessageList: Bool
    public let maxTimeIntervalBetweenMessagesInGroup: TimeInterval
    public let cacheSizeOnChatDismiss: Int
    public let iPadSplitViewEnabled: Bool
    public let scrollingAnchor: UnitPoint
    public let showNewMessagesSeparator: Bool
    public let handleTabBarVisibility: Bool
    public let messageListAlignment: MessageListAlignment
    public let uniqueReactionsEnabled: Bool
    public let localLinkDetectionEnabled: Bool
    public let isMessageEditedLabelEnabled: Bool
    public let markdownSupportEnabled: Bool
    /// The policy describing how video attachments are cached on disk.
    ///
    /// When `nil`, video attachment caching is disabled. This is the default.
    public let videoAttachmentCachingPolicy: VideoAttachmentCachingPolicy?
    /// Whether users can block and unblock other users.
    ///
    /// When `false`, the block and unblock actions are hidden in message actions, channel list actions and the channel info screen.
    public let userBlockingEnabled: Bool

    /// A boolean to enable hiding the commands overlay when tapping the message list.
    ///
    /// It is enabled by default.
    public let hidesCommandsOverlayOnMessageListTap: Bool

    /// A boolean to enable hiding the attachments keyboard picker when tapping the message list.
    ///
    /// It is enabled by default.
    public let hidesAttachmentsPickersOnMessageListTap: Bool

    /// The width used for attachment previews in the message list.
    public let attachmentPreviewWidth: CGFloat

    /// A boolean to enable the alert actions for bounced messages.
    ///
    /// By default it is true and the bounced actions are displayed as an alert instead of a context menu.
    public let bouncedMessagesAlertActionsEnabled: Bool

    public let skipEditedMessageLabel: (ChatMessage) -> Bool

    /// A boolean value indicating if draft messages should be enabled.
    ///
    /// If enabled, the SDK will save the message content as a draft when the user navigates away from the composer.
    public let draftMessagesEnabled: Bool

    /// Highlights the message background when jumping to a message.
    ///
    /// By default it is enabled and it uses the color from `ColorPalette.messageCellHighlightBackground`.
    public let highlightMessageWhenJumping: Bool
    
    /// A style for displaying the title of a navigation bar.
    public var navigationBarDisplayMode: NavigationBarItem.TitleDisplayMode
    
    /// Returns the supported  message actions.
    ///
    /// After the channel's edit or delete window, the default Edit and Delete actions tell the user the window has expired.
    /// To hide them instead, filter ``MessageActionId/edit`` and ``MessageActionId/delete`` out of
    /// `MessageAction.defaultActions(for:)` with `ChatChannel.isEditWindowExpired(for:)` and `isDeleteWindowExpired(for:)`.
    /// - Parameter options: the options for getting supported message actions.
    /// - Returns: list of `MessageAction` items.
    public var supportedMessageActions: @MainActor (SupportedMessageActionsOptions) -> [MessageAction]

    /// A boolean value that determines whether the messages should start at the top
    /// of the list when there are few messages. By default it is `false`.
    public let shouldMessagesStartAtTheTop: Bool

    /// How the transcripts of voice recordings are shown in the message list.
    public let voiceTranscriptOptions: VoiceTranscriptOptions

    func isEditedLabelShown(for message: ChatMessage) -> Bool {
        isMessageEditedLabelEnabled
            && !skipEditedMessageLabel(message)
            && message.textUpdatedAt != nil
            && !message.isDeleted
    }
}

/// Options for showing the transcripts of voice recordings in the message list.
public struct VoiceTranscriptOptions: Sendable {
    /// The number of characters of a transcript shown in the message list. By default it is `400`.
    ///
    /// A longer transcript is cut at the last whole word within the limit, and the full transcript opens in a sheet.
    public let characterLimit: Int
    /// Whether the languages detected in a transcript are listed under its text. By default it is `false`.
    public let showLanguages: Bool

    public init(characterLimit: Int = 400, showLanguages: Bool = false) {
        self.characterLimit = max(0, characterLimit)
        self.showLanguages = showLanguages
    }
}

/// Contains information about the message paddings.
public final class MessagePaddings {
    /// Horizontal padding for messages.
    public let horizontal: CGFloat
    public let quotedViewPadding: CGFloat
    public let singleBottom: CGFloat
    public let groupBottom: CGFloat

    public init(
        horizontal: CGFloat = 16,
        quotedViewPadding: CGFloat = 16,
        singleBottom: CGFloat = 8,
        groupBottom: CGFloat = 4
    ) {
        self.horizontal = horizontal
        self.quotedViewPadding = quotedViewPadding
        self.singleBottom = singleBottom
        self.groupBottom = groupBottom
    }
}

/// Defines where the date indicator in the message list is placed.
public enum DateIndicatorPlacement {
    case none
    case overlay
    case messageList
}

/// Used to show and hide different helper views around the message.
public final class MessageDisplayOptions {
    public let showIncomingMessageAvatar: Bool
    public let showOutgoingMessageAvatar: Bool
    public let showAvatarsInGroups: Bool
    public let showMessageDate: Bool
    public let showAuthorName: Bool
    public let animateChanges: Bool
    public let dateLabelSize: CGFloat
    public let lastInGroupHeaderSize: CGFloat
    public let newMessagesSeparatorSize: CGFloat
    public let minimumSwipeGestureDistance: CGFloat
    public let currentUserMessageTransition: AnyTransition
    public let otherUserMessageTransition: AnyTransition
    public let shouldAnimateReactions: Bool
    public let reactionsPlacement: ReactionsPlacement
    public let reactionsStyle: ReactionsStyle
    public let showOriginalTranslatedButton: Bool
    public let messageLinkDisplayResolver: @MainActor (ChatMessage) -> [NSAttributedString.Key: Any]
    public let spacerWidth: @MainActor (CGFloat) -> CGFloat
    public let reactionsTopPadding: (ChatMessage) -> CGFloat
    public let dateSeparator: (ChatMessage, ChatMessage) -> Date?

    public init(
        showIncomingMessageAvatar: Bool = true,
        showOutgoingMessageAvatar: Bool = false,
        showAvatarsInGroups: Bool = true,
        showMessageDate: Bool = true,
        showAuthorName: Bool = true,
        animateChanges: Bool = true,
        overlayDateLabelSize: CGFloat = 40,
        lastInGroupHeaderSize: CGFloat = 0,
        newMessagesSeparatorSize: CGFloat = 50,
        minimumSwipeGestureDistance: CGFloat = 30,
        currentUserMessageTransition: AnyTransition = .identity,
        otherUserMessageTransition: AnyTransition = .identity,
        shouldAnimateReactions: Bool = true,
        reactionsPlacement: ReactionsPlacement = .top,
        reactionsStyle: ReactionsStyle = .segmented,
        showOriginalTranslatedButton: Bool = true,
        messageLinkDisplayResolver: @escaping @MainActor (ChatMessage) -> [NSAttributedString.Key: Any] = MessageDisplayOptions
            .defaultLinkDisplay,
        spacerWidth: @escaping @MainActor (CGFloat) -> CGFloat = MessageDisplayOptions.defaultSpacerWidth,
        reactionsTopPadding: @escaping (ChatMessage) -> CGFloat = MessageDisplayOptions.defaultReactionsTopPadding,
        dateSeparator: @escaping (ChatMessage, ChatMessage) -> Date? = MessageDisplayOptions.defaultDateSeparator
    ) {
        self.showIncomingMessageAvatar = showIncomingMessageAvatar
        self.showOutgoingMessageAvatar = showOutgoingMessageAvatar
        self.showAvatarsInGroups = showAvatarsInGroups
        self.showAuthorName = showAuthorName
        self.showMessageDate = showMessageDate
        self.animateChanges = animateChanges
        dateLabelSize = overlayDateLabelSize
        self.minimumSwipeGestureDistance = minimumSwipeGestureDistance
        self.currentUserMessageTransition = currentUserMessageTransition
        self.otherUserMessageTransition = otherUserMessageTransition
        self.messageLinkDisplayResolver = messageLinkDisplayResolver
        self.lastInGroupHeaderSize = lastInGroupHeaderSize
        self.shouldAnimateReactions = shouldAnimateReactions
        self.spacerWidth = spacerWidth
        self.reactionsTopPadding = reactionsTopPadding
        self.newMessagesSeparatorSize = newMessagesSeparatorSize
        self.dateSeparator = dateSeparator
        self.reactionsPlacement = reactionsPlacement
        self.reactionsStyle = reactionsStyle
        self.showOriginalTranslatedButton = showOriginalTranslatedButton
    }

    public func showAvatars(for channel: ChatChannel, incoming: Bool) -> Bool {
        if !channel.isDirectMessageChannel && !showAvatarsInGroups {
            return false
        }
        return incoming ? showIncomingMessageAvatar : showOutgoingMessageAvatar
    }
    
    public static func defaultDateSeparator(message: ChatMessage, previous: ChatMessage) -> Date? {
        let isDifferentDay = !Calendar.current.isDate(
            message.createdAt,
            equalTo: previous.createdAt,
            toGranularity: .day
        )
        if isDifferentDay {
            return message.createdAt
        } else {
            return nil
        }
    }

    public static var defaultLinkDisplay: @MainActor (ChatMessage) -> [NSAttributedString.Key: Any] {
        { _ in
            [
                NSAttributedString.Key.foregroundColor: InjectedValues[\.colors].accentPrimary
            ]
        }
    }

    /// The spacer is the empty region on the side opposite the avatar.
    /// It mirrors the avatar side layout plus an extra offset so incoming
    /// and outgoing bubbles don't start at the same horizontal position.
    ///
    /// Incoming message (bubble left-aligned):
    /// |<-pad->|<-avatar->|<-gap->|<--bubble-->|<------spacer------>|
    /// |  16   |    32    |   8   |  up to 264 | 16+32+8+26 = 82   |
    ///
    /// Outgoing message (bubble right-aligned):
    /// |<------spacer------>|<--bubble-->|<-gap->|<-avatar->|<-pad->|
    /// | 16+32+8+26 = 82   | up to 264  |   8   |    32    |  16   |
    public static var defaultSpacerWidth: @MainActor (CGFloat) -> (CGFloat) {
        { availableWidth in
            if availableWidth > 500 {
                return (availableWidth * 0.4).rounded()
            } else {
                @Injected(\.utils) var utils
                @Injected(\.tokens) var tokens
                let padding = utils.messageListConfig.messagePaddings.horizontal
                let avatarWithSpacing = AvatarSize.medium + tokens.spacingXs
                let additionalOffset: CGFloat = 26
                return padding + avatarWithSpacing + additionalOffset
            }
        }
    }
    
    public static var defaultReactionsTopPadding: (ChatMessage) -> CGFloat {
        { _ in 19 }
    }
}

/// Type of message list. Currently only `messaging` is supported.
public enum MessageListType {
    case messaging
    case team
    case livestream
    case commerce
}

public enum ReactionsPlacement {
    case top
    case bottom
}

public enum ReactionsStyle {
    case clustered
    case segmented
}

/// The alignment of the messages in the message list.
public enum MessageListAlignment {
    /// Standard message alignment.
    /// The current user's messages are on the right.
    /// The other users' messages are on the left.
    case standard
    /// Everything is left aligned.
    case leftAligned
}
