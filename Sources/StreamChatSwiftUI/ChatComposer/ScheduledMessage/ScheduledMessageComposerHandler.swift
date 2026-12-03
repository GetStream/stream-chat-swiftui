//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import Foundation
import StreamChat
import SwiftUI

/// Holds the scheduled message state of `MessageComposerViewModel` and works out what the composer shows. The view
/// model runs the actions that need the content of the composer and passes its values here.
@MainActor final class ScheduledMessageComposerHandler: ObservableObject {
    @Published var actionsShown = false
    @Published var customTimeShown = false
    @Published var listShown = false
    private(set) var usage: ScheduledMessagesUsage?
    @Published private(set) var bannerState: ScheduledMessagesBannerState? {
        didSet {
            // A message that fails at its send time is only shown in the banner otherwise.
            guard let count = bannerState?.failedCount, count > oldValue?.failedCount ?? 0 else { return }
            ComposerAccessibilityAnnouncer.announce(L10n.Composer.ScheduledMessagesBanner.failed(count))
        }
    }

    // It is kept while the custom time view is shown, because the composer is cleared before the view is dismissed.
    private(set) var preview = ScheduledMessagePreview(title: "", subtitle: "")

    var editedMessage: Binding<ScheduledMessage?>? {
        didSet { updateBannerState() }
    }

    @Published var editedMessageTimeShown = false
    // The quote of the edited message, `nil` once it is removed.
    @Published private(set) var editedMessageQuotedMessageId: MessageId?
    // Why the SDK refuses to save the edited message, `nil` when it can be saved.
    @Published private var editedMessageValidationError: Error?
    @Published private var isLoadingEditedMessageAttachments = false
    // Set once the composer is filled with the edited message. It stays set after the edit ends, so the composer is
    // filled once and never saves or deletes a draft.
    private(set) var isFilledWithEditedMessage = false

    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    private let channelController: ChatChannelController
    // The thread of the composer, `nil` in the channel.
    private let threadId: MessageId?
    private var sentMessageId: MessageId?

    init(channelController: ChatChannelController, threadId: MessageId?) {
        self.channelController = channelController
        self.threadId = threadId
        bannerState = makeBannerState()
    }

    // MARK: - Scheduling

    var canSchedule: Bool {
        !isEditing && channelController.channel?.canScheduleMessage == true
    }

    var reachedLimit: Int? {
        guard let usage else { return nil }
        if let limit = usage.channelLimit, usage.channelCount >= limit {
            return limit
        }
        if let limit = usage.userLimit, usage.userCount >= limit {
            return limit
        }
        return nil
    }

    /// Shows the actions after the message was validated for scheduling, or returns the error text when it can't be
    /// scheduled. At the limit of scheduled messages the actions are shown disabled.
    func showActions(validationError: Error?) -> String? {
        switch validationError {
        case nil, is ClientError.ScheduledMessagesChannelLimitReached, is ClientError.ScheduledMessagesUserLimitReached:
            showActionsWithUsage()
            return nil
        case let error?:
            return errorText(for: error)
        }
    }

    func showCustomTime(text: String, assets: TotalAddedAssets, repliedMessage: ChatMessage?) {
        let title: String
        if let repliedMessage {
            title = L10n.Composer.Quoted.replyTo(repliedMessage.author.name ?? repliedMessage.author.id)
        } else {
            let channelName = channelController.channel.flatMap {
                utils.channelNameFormatter.format(channel: $0, forCurrentUserId: chatClient.currentUserId)
            }
            title = L10n.Composer.ScheduleMessage.Preview.messageTo(channelName ?? "")
        }
        preview = makePreview(title: title, text: text, assets: assets)
        customTimeShown = true
    }

    func messageScheduled(at date: Date) {
        hideViews()
        let scheduledAt = utils.scheduledMessagesConfig.dateFormatter.format(date)
        ComposerAccessibilityAnnouncer.announce(L10n.Composer.ScheduleMessage.Accessibility.scheduled(scheduledAt))
    }

    /// Hides the views for scheduling and returns the error text. An edit ends when its message no longer exists.
    func schedulingFailed(_ error: Error) -> String {
        hideViews()
        let text = errorText(for: error)
        if error is ClientError.ScheduledMessageDoesNotExist {
            editedMessage?.wrappedValue = nil
        } else if isEditing, error is ClientError.ScheduledMessageQuotesADeletedMessage {
            // The quote was deleted after the last check, and the banner offers to remove it.
            editedMessageValidationError = error
            updateBannerState()
        }
        return text
    }

    private func showActionsWithUsage() {
        channelController.scheduledMessagesUsage { [weak self] result in
            guard let self else { return }
            // Without the usage the view opens with no limit. Scheduling still checks the limits.
            usage = try? result.get()
            actionsShown = true
        }
    }

    private func hideViews() {
        customTimeShown = false
        actionsShown = false
        editedMessageTimeShown = false
    }

    private func errorText(for error: Error) -> String {
        let text = channelController.channel.map {
            utils.scheduledMessagesConfig.validationErrorFormatter.format(error, channel: $0, editing: isEditing)
        }
        return text ?? L10n.Composer.ScheduleMessage.Error.generic
    }

    private func makePreview(title: String, text: String, assets: TotalAddedAssets) -> ScheduledMessagePreview {
        let resolver = MessageAttachmentPreviewResolver(assets: assets)
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return ScheduledMessagePreview(
            title: title,
            subtitle: text.isEmpty ? resolver.previewDescription ?? "" : text,
            icon: resolver.previewIcon,
            thumbnail: resolver.previewThumbnail
        )
    }

    // MARK: - Banner

    var listParentMessageId: MessageId? {
        bannerState?.showsLimit == true ? nil : threadId
    }

    func snackBarActionTitle(for snackBarText: String?) -> String? {
        snackBarText == L10n.Composer.ScheduledMessagesBanner.sent ? L10n.Composer.ScheduledMessagesBanner.view : nil
    }

    func makeListViewModel() -> ScheduledMessageListViewModel? {
        guard let cid = channelController.cid else { return nil }
        return ViewModelsFactory.makeScheduledMessageListViewModel(
            scheduledMessageListController: channelController.client.scheduledMessageListController(
                query: .init(filter: .equal(.cid, to: cid))
            ),
            parentMessageId: listParentMessageId
        )
    }

    func updateBannerState() {
        let state = makeBannerState()
        if state != bannerState {
            bannerState = state
        }
    }

    /// Returns what the composer shows for the event, `nil` when it shows nothing.
    func eventReceived(_ event: any Event) -> EventNotice? {
        if let id = editedMessage?.wrappedValue?.id {
            return editedMessageEventReceived(event, id: id)
        } else if let event = event as? ScheduledMessageSentEvent, event.isSentNow, event.cid == channelController.cid {
            return sentMessageNotice(for: event)
        }
        return nil
    }

    func jumpToSentMessage() {
        guard let sentMessageId else { return }
        let request = JumpToMessageRequest(
            cid: channelController.cid,
            parentMessageId: threadId,
            messageId: sentMessageId
        )
        NotificationCenter.default.post(name: .jumpToMessageNotification, object: request)
    }

    private func makeBannerState() -> ScheduledMessagesBannerState? {
        if isEditing {
            // The edit can't be saved until the quote is removed.
            guard editedMessageValidationError is ClientError.ScheduledMessageQuotesADeletedMessage else { return nil }
            return ScheduledMessagesBannerState(scheduledMessages: [], channelCount: 0, channelLimit: nil, quoteDeleted: true)
        }
        guard let channel = channelController.channel else { return nil }
        // Failed messages show without the capability too, for example in a frozen channel, so they stay reachable.
        let scheduledMessages = channel.scheduledMessages.filter { channel.canScheduleMessage || $0.status == .failed }
        let state = ScheduledMessagesBannerState(
            scheduledMessages: scheduledMessages.filter { threadId == nil || $0.message.parentMessageId == threadId },
            channelCount: scheduledMessages.filter { $0.status != .failed }.count,
            channelLimit: channel.config.scheduledMessagesMaxPerChannel,
            quoteDeleted: false
        )
        return state.scheduledMessages.isEmpty && !state.showsLimit ? nil : state
    }

    private func sentMessageNotice(for event: ScheduledMessageSentEvent) -> EventNotice? {
        let message = event.scheduledMessage.message
        let isInMessageList: Bool
        if let threadId {
            isInMessageList = message.parentMessageId == threadId
        } else {
            isInMessageList = message.parentMessageId == nil || message.showReplyInChannel
        }
        guard isInMessageList else { return nil }
        sentMessageId = event.messageId
        return .sent
    }

    // MARK: - Edit

    var isEditing: Bool {
        editedMessage?.wrappedValue != nil
    }

    var editedMessageTitle: String? {
        isEditing ? L10n.Composer.Title.editScheduled : nil
    }

    // The edited scheduled message is shown as the edited message, and dismissing it ends the edit.
    var editedMessageAsMessage: Binding<ChatMessage?>? {
        guard let editedMessage, isEditing else { return nil }
        return Binding(
            get: { editedMessage.wrappedValue?.message },
            set: { if $0 == nil { editedMessage.wrappedValue = nil } }
        )
    }

    func canSaveEditedMessage(hasContent: Bool) -> Bool {
        guard let scheduledMessage = editedMessage?.wrappedValue else { return false }
        return hasContent
            && scheduledMessage.status != .sending
            && editedMessageValidationError == nil
            // Saving replaces the attachments, so it waits until the ones of the message are in the composer.
            && !isLoadingEditedMessageAttachments
    }

    /// Returns the edited message when the composer isn't filled with it yet, and marks the composer as filled. The
    /// quote is set first, so the validation that filling the text starts already sees it.
    func beginFillingEditedMessage() -> ScheduledMessage? {
        guard !isFilledWithEditedMessage, let scheduledMessage = editedMessage?.wrappedValue else { return nil }
        isFilledWithEditedMessage = true
        editedMessageQuotedMessageId = scheduledMessage.quotedMessageId
        isLoadingEditedMessageAttachments = true
        return scheduledMessage
    }

    func editedMessageAttachmentsLoaded() {
        isLoadingEditedMessageAttachments = false
    }

    func removeEditedMessageQuote() {
        editedMessageQuotedMessageId = nil
    }

    /// Stores why the SDK refuses the edited message, and returns the error text when the text became a command.
    func editedMessageValidated(error: Error?) -> String? {
        let becameCommand = error is ClientError.ScheduledMessageHasACommand
            && !(editedMessageValidationError is ClientError.ScheduledMessageHasACommand)
        // A failed message at the limit can still be saved, and the time view shows the limit.
        let isLimit = error is ClientError.ScheduledMessagesChannelLimitReached
            || error is ClientError.ScheduledMessagesUserLimitReached
        editedMessageValidationError = isLimit ? nil : error
        updateBannerState()
        return becameCommand ? error.map(errorText(for:)) : nil
    }

    /// A message the server failed to send, or a failed one whose time has passed, needs a new time before saving.
    func needsNewTime(_ scheduledMessage: ScheduledMessage, scheduledAt: Date?) -> Bool {
        let serverFailed = if case .serverFailedPublishing = scheduledMessage.failure { true } else { false }
        return scheduledAt == nil
            && scheduledMessage.status == .failed
            && (serverFailed || scheduledMessage.scheduledAt <= Date())
    }

    func showEditedMessageTime(for scheduledMessage: ScheduledMessage, text: String, assets: TotalAddedAssets) {
        channelController.scheduledMessagesUsage { [weak self] result in
            guard let self else { return }
            // Without the usage the view opens with no limit. Saving still checks the limits.
            usage = try? result.get()
            let date = utils.scheduledMessagesConfig.dateFormatter.format(scheduledMessage.scheduledAt)
            preview = makePreview(title: L10n.Composer.ScheduledMessagesBanner.scheduledFor(date), text: text, assets: assets)
            editedMessageTimeShown = true
        }
    }

    func editedMessageSaved() {
        editedMessageTimeShown = false
        editedMessage?.wrappedValue = nil
    }

    private func editedMessageEventReceived(_ event: any Event, id: String) -> EventNotice? {
        switch event {
        case let event as ScheduledMessageSentEvent where event.scheduledMessage.id == id:
            return .editedMessageSent
        case let event as ScheduledMessageDeletedEvent where event.scheduledMessage.id == id:
            editedMessage?.wrappedValue = nil
        case let event as ScheduledMessageUpdatedEvent where event.scheduledMessage.id == id:
            editedMessage?.wrappedValue = event.scheduledMessage
        case let event as ScheduledMessageFailedEvent where event.scheduledMessage.id == id:
            editedMessage?.wrappedValue = event.scheduledMessage
        default:
            break
        }
        return nil
    }
}

extension ScheduledMessageComposerHandler {
    /// What the composer shows for an event of a scheduled message.
    enum EventNotice {
        /// A scheduled message of the message list was sent.
        case sent
        /// The edited scheduled message was sent. Validating the edit again finds that it can't be saved.
        case editedMessageSent
    }
}
