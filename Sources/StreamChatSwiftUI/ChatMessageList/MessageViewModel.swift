//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import StreamChat

/// The view model that contains the logic for displaying a message in the message list view.
@MainActor open class MessageViewModel: ObservableObject {
    @Injected(\.utils) private var utils
    @Injected(\.chatClient) private var chatClient

    @Published public internal(set) var message: ChatMessage
    @Published public internal(set) var channel: ChatChannel
    @available(*, deprecated, message: "No longer used. The reactions overlay now scrolls its whole content when it exceeds the screen, so the message no longer needs its own scroll view.")
    @Published public var usesScrollView: Bool = false
    public let isInThread: Bool
    private var cancellables = Set<AnyCancellable>()

    public init(
        message: ChatMessage,
        channel: ChatChannel,
        isInThread: Bool = false
    ) {
        self.message = message
        self.channel = channel
        self.isInThread = isInThread
        utils.originalTranslationsStore.$originalTextMessageIds.sink(
            receiveValue: { [weak self] _ in
                self?.objectWillChange.send()
            }
        )
        .store(in: &cancellables)
    }

    // MARK: - Inputs

    /// Show the original text of the message.
    public func showOriginalText() {
        utils.originalTranslationsStore.showOriginalText(for: message.id)
    }

    /// Hide the original text of the message to show the translated text.
    public func hideOriginalText() {
        utils.originalTranslationsStore.hideOriginalText(for: message.id)
    }

    // MARK: - Outputs

    public var originalTextShown: Bool {
        utils.originalTranslationsStore.shouldShowOriginalText(for: message.id)
    }

    public var systemMessageShown: Bool {
        message.type == .system || (message.type == .error && message.isBounced == false)
    }

    public var reactionsShown: Bool {
        !message.reactionScores.isEmpty
            && !message.isDeleted
            && channel.config.reactionsEnabled == true
    }

    public var topReactionsShown: Bool {
        messageListConfig.messageDisplayOptions.reactionsPlacement != .bottom && reactionsShown
    }

    public var bottomReactionsShown: Bool {
        messageListConfig.messageDisplayOptions.reactionsPlacement != .top && reactionsShown
    }

    public var failureIndicatorShown: Bool {
        message.isLastActionFailed && !message.text.isEmpty
    }

    open var authorAndDateShown: Bool {
        return !message.isRightAligned
            && channel.memberCount > 2
            && messageListConfig.messageDisplayOptions.showAuthorName
    }

    open var messageDateShown: Bool {
        messageListConfig.messageDisplayOptions.showMessageDate
    }

    /// Whether the played receipt shows below the message: only for the current user's messages that someone
    /// else played, in channels whose type has the played mark on (see `ChannelConfig.markTypes`).
    open var playedReceiptShown: Bool {
        Self.isPlayedReceiptShown(for: message, in: channel)
    }

    public var isPinned: Bool {
        message.isPinned
    }

    public var pinnedByText: String {
        if message.pinDetails?.pinnedBy.id == chatClient.currentUserId {
            return L10n.Message.Cell.pinnedByYou
        }
        let name = message.pinDetails?.pinnedBy.name ?? L10n.Message.Cell.unknownPin
        return "\(L10n.Message.Cell.pinnedBy) \(name)"
    }

    public var isRightAligned: Bool {
        message.isRightAligned
    }

    /// Whether the message bubble contains elements that should remain separate
    /// VoiceOver stops (attachments, polls, quotes, or failure affordances).
    public var keepsBubbleAccessibilityChildrenFocusable: Bool {
        if failureIndicatorShown {
            return true
        }
        let resolver = utils.messageTypeResolver
        if resolver.isDeleted(message: message) {
            return false
        }
        if resolver.hasCustomAttachment(message: message) || resolver.hasGiphyAttachment(message: message) {
            return true
        }
        if message.poll != nil || message.quotedMessage != nil || !message.attachmentCounts.isEmpty {
            return true
        }
        return false
    }

    public var messageAuthor: ChatUser? {
        guard messageListConfig.messageDisplayOptions.showAvatars(for: channel, incoming: !isRightAligned) else { return nil }
        return message.author
    }

    public func isHighlighted(messageId: String?) -> Bool {
        messageListConfig.highlightMessageWhenJumping && messageId == message.messageId
    }

    public var isDoubleTapOverlayEnabled: Bool {
        messageListConfig.doubleTapOverlayEnabled
    }

    open var isSwipeToQuoteReplyPossible: Bool {
        message.isInteractionEnabled && channel.config.quotesEnabled == true
    }

    /// The translation language to use for displaying the message text.
    ///
    /// Returns the channel's membership language when the original text is not shown,
    /// otherwise `nil` to display the original text.
    public var translationLanguage: TranslationLanguage? {
        guard !originalTextShown else { return nil }
        return channel.membership?.language
    }

    public var translatedText: String? {
        if let language = channel.membership?.language,
           let translatedText = message.textContent(for: language) {
            return translatedText
        }

        return nil
    }

    /// Whether the message is shown translated: its text, or the name or options of its poll.
    public var isTranslated: Bool {
        if translatedText != nil { return true }
        guard !message.isDeleted, let language = channel.membership?.language else { return false }
        return message.poll?.hasTranslation(for: language) == true
    }

    public var translatedLanguageText: String? {
        guard let localizedName = channel.membership?.language?.localizedName else {
            return nil
        }
        
        return L10n.Message.translatedTo(localizedName)
    }

    public var annotationsShown: Bool {
        isPinned
            || sentInChannelShown
            || repliedToThreadShown
            || hasReminder
            || isTranslated
    }

    public var threadRepliesShown: Bool {
        !isInThread && message.replyCount > 0
    }

    public var sentInChannelShown: Bool {
        isInThread && message.showReplyInChannel && message.parentMessageId != nil
    }

    public var repliedToThreadShown: Bool {
        !isInThread && message.showReplyInChannel && message.parentMessageId != nil
    }

    /// Whether the message has an active reminder set.
    public var hasReminder: Bool {
        channel.config.messageRemindersEnabled && message.reminder != nil
    }

    /// Formatted text describing when the reminder fires (e.g. "in 1 hour").
    public var reminderTimeText: String? {
        guard channel.config.messageRemindersEnabled else { return nil }
        guard let remindAt = message.reminder?.remindAt else { return nil }
        return utils.messageRemindersFormatter.format(remindAt)
    }

    // MARK: - Accessibility

    /// The VoiceOver sender prefix for the message: "You" for the current user's
    /// messages, otherwise the author's display name. Always included so that
    /// continuation messages keep their sender context.
    public var accessibilitySenderName: String {
        utils.messageAccessibilityFormatter.senderName(for: message)
    }

    /// Builds the combined VoiceOver announcement for a plain text/emoji message.
    ///
    /// The sender and time are always announced - including on continuation
    /// messages in a sequence - so navigating directly to any message keeps the
    /// "who" and "when" context. The delivery status is only announced on the
    /// last message in a sequence, mirroring the visual UI.
    ///
    /// - Parameter showsAllInfo: Whether the message is the last in a sequence
    ///   (and therefore shows the delivery status).
    public func accessibilityLabel(showsAllInfo: Bool) -> String {
        var parts = [
            accessibilitySenderName,
            accessibilityContentText,
            L10n.Message.Accessibility.sentTime(accessibilityTimeText)
        ]
        if let played = accessibilityPlayedReceiptText {
            parts.append(played)
        }
        if showsAllInfo, let status = accessibilityDeliveryStatusText {
            parts.append(status)
        }
        return parts.filter { !$0.isEmpty }.joined(separator: ", ")
    }

    /// The composite label that an attachment caption should adopt so that
    /// focusing the caption reads the same full context (sender, content, time
    /// and delivery status) as a message without attachments.
    ///
    /// Returns `nil` for messages without a caption, so the label is only built
    /// for the messages that actually consume it.
    public func captionAccessibilityLabel(showsAllInfo: Bool) -> String? {
        guard hasAttachmentCaption else { return nil }
        return accessibilityLabel(showsAllInfo: showsAllInfo)
    }

    private var hasAttachmentCaption: Bool {
        !message.text.isEmpty && !message.attachmentCounts.isEmpty
    }

    private var accessibilityContentText: String {
        if utils.messageTypeResolver.isDeleted(message: message) {
            return L10n.Message.deletedMessagePlaceholder
        }
        return message.textContent(for: translationLanguage) ?? message.adjustedText
    }

    private var accessibilityTimeText: String {
        utils.messageAccessibilityFormatter.sentTime(for: message)
    }

    /// The delivery status announced for the current user's last message in a
    /// sequence: "read", "delivered" or "sent". `nil` for incoming messages or
    /// when read events are disabled.
    private var accessibilityDeliveryStatusText: String? {
        guard !utils.messageTypeResolver.isDeleted(message: message) else { return nil }
        guard Self.isDeliveryStatusShown(for: message, in: channel) else { return nil }
        let readUsers = channel.readUsers(currentUserId: chatClient.currentUserId, message: message)
        if !readUsers.isEmpty {
            return L10n.Message.Accessibility.statusRead
        }
        if message.deliveryStatus(for: channel) == .delivered {
            return L10n.Message.Accessibility.statusDelivered
        }
        return L10n.Message.Accessibility.statusSent
    }

    private var accessibilityPlayedReceiptText: String? {
        guard playedReceiptShown else { return nil }
        if channel.isOneToOne {
            return L10n.Message.Accessibility.statusPlayed
        }
        return L10n.Message.Accessibility.statusPlayedBy(message.playedCount)
    }

    // MARK: - Helpers

    static func isDeliveryStatusShown(for message: ChatMessage, in channel: ChatChannel) -> Bool {
        message.isSentByCurrentUser && channel.config.readEventsEnabled
    }

    static func isPlayedReceiptShown(for message: ChatMessage, in channel: ChatChannel) -> Bool {
        channel.config.markTypes.contains(.played)
            && message.isSentByCurrentUser
            && !message.isDeleted
            && message.playedCount > 0
    }

    static func isEditedLabelShown(for message: ChatMessage) -> Bool {
        let messageListConfig = InjectedValues[\.utils].messageListConfig
        return messageListConfig.isMessageEditedLabelEnabled
            && !messageListConfig.skipEditedMessageLabel(message)
            && message.textUpdatedAt != nil
            && !message.isDeleted
    }

    private var messageListConfig: MessageListConfig {
        utils.messageListConfig
    }
}

/// A singleton store that keeps track of which messages have their original text shown.
///
/// **Note:** This is not thread-safe, it should only be used on the main thread.
public class MessageOriginalTranslationsStore: ObservableObject {
    init() {}

    @Published var originalTextMessageIds: Set<MessageId> = []

    public func shouldShowOriginalText(for messageId: MessageId) -> Bool {
        originalTextMessageIds.contains(messageId)
    }

    public func showOriginalText(for messageId: MessageId) {
        originalTextMessageIds.insert(messageId)
    }

    public func hideOriginalText(for messageId: MessageId) {
        originalTextMessageIds.remove(messageId)
    }

    public func clear() {
        originalTextMessageIds.removeAll()
    }
}
