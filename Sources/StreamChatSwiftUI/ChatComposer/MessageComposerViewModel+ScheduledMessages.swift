//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import StreamChat
import SwiftUI

enum ScheduledMessageSheet: Identifiable {
    case actions(usage: ScheduledMessagesUsage?, customTime: ScheduledMessageTimeSheet? = nil)
    case reschedule(message: ScheduledMessage, time: ScheduledMessageTimeSheet)

    enum ID: Hashable {
        case actions
        case reschedule(String)
    }

    var id: ID {
        switch self {
        case .actions: .actions
        case let .reschedule(message, _): .reschedule(message.id)
        }
    }
}

struct ScheduledMessageTimeSheet: Identifiable {
    let id = UUID()
    let usage: ScheduledMessagesUsage?
    let preview: ScheduledMessagePreview
}

// MARK: - Scheduling

extension MessageComposerViewModel {
    /// A Boolean value indicating whether the current user can schedule messages in the channel.
    public var canScheduleMessage: Bool {
        !isEditingScheduledMessage && channelController.channel?.canScheduleMessage == true
    }

    /// Shows the view for picking when the message in the composer is sent.
    ///
    /// The view disables its actions when the channel limit is reached. The user limit is enforced when scheduling.
    public func showScheduledMessageComposerActions() {
        loadScheduledMessagesUsage { [weak self] usage in
            guard let self, scheduledMessageSheet == nil, !isEditingScheduledMessage, !isSendingMessage else { return }
            scheduledMessageSheet = .actions(usage: usage)
        }
    }

    /// Shows the view for picking a custom time.
    public func showScheduledMessageCustomTime() {
        loadScheduledMessagesUsage { [weak self] usage in
            guard let self else { return }
            let quotedMessage = self.quotedMessage?.wrappedValue
            let title: String
            if let repliedMessage = quotedMessage ?? messageController?.message {
                title = L10n.Composer.Quoted.replyTo(repliedMessage.author.name ?? repliedMessage.author.id)
            } else {
                let channelName = channelController.channel.flatMap {
                    utils.channelNameFormatter.format(channel: $0, forCurrentUserId: channelController.client.currentUserId)
                }
                title = L10n.Composer.ScheduleMessage.Preview.messageTo(channelName ?? "")
            }
            scheduledMessageCustomTimeSheet = makeScheduledMessageTimeSheet(
                title: title,
                usage: usage
            )
        }
    }

    var scheduledMessageCustomTimeSheet: ScheduledMessageTimeSheet? {
        get {
            guard case let .actions(_, customTime) = scheduledMessageSheet else { return nil }
            return customTime
        }
        set {
            guard case let .actions(usage, customTime) = scheduledMessageSheet,
                  customTime?.id != newValue?.id else { return }
            scheduledMessageSheet = .actions(usage: usage, customTime: newValue)
        }
    }

    /// Schedules the message in the composer to be sent at the given date.
    ///
    /// The message is saved on the device, and the composer is cleared without waiting for the server. When the SDK
    /// can't save it, for example because it has a slash command, the composer keeps it and the snack bar shows why.
    /// A message the server fails to schedule stays with the scheduled messages of the channel as failed. Without a
    /// connection, the message is scheduled once connected, or sent right away when its time has passed.
    public func scheduleMessage(
        at date: Date,
        silent: Bool = false,
        skipPush: Bool = false,
        extraData: [String: RawJSON] = [:]
    ) {
        guard !isSendingMessage else { return }
        isSendingMessage = true
        stopPreviewPlaybackIfNeeded()
        clearRemovedMentions()

        let attachments: [AnyAttachmentPayload]
        do {
            attachments = try convertAddedAssetsToPayloads()
        } catch {
            failScheduling(error)
            return
        }

        let completion: @MainActor (Result<ScheduledMessage, Error>) -> Void = { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                clearInputData()
                let scheduledAt = utils.scheduledMessageDateFormatter.format(date)
                ComposerAccessibilityAnnouncer.announce(L10n.Composer.ScheduleMessage.Accessibility.scheduled(scheduledAt))
                DispatchQueue.main.asyncAfter(deadline: .now() + Self.clearTextDelay) { [weak self] in
                    self?.quotedMessage?.wrappedValue = nil
                }
                didSaveScheduledMessage?()
            case let .failure(error):
                failScheduling(error)
            }
        }
        if let messageController {
            messageController.scheduleReply(
                text: messageText,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                showReplyInChannel: showReplyInChannel,
                silent: silent,
                quotedMessageId: quotedMessage?.wrappedValue?.id,
                skipPush: skipPush,
                scheduledAt: date,
                extraData: extraData,
                completion: completion
            )
        } else {
            channelController.scheduleMessage(
                text: messageText,
                silent: silent,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                quotedMessageId: quotedMessage?.wrappedValue?.id,
                skipPush: skipPush,
                scheduledAt: date,
                extraData: extraData,
                completion: completion
            )
        }
    }

    func defaultScheduledMessageComposerActions() -> [ScheduledMessageComposerAction] {
        let formatter = utils.scheduledMessageDateFormatter
        let icon = images.scheduleMessageTime
        let tomorrowMorning = Date.tomorrowMorning
        let mondayMorning = Date.nextMondayMorning
        let dates = [tomorrowMorning, Date.tomorrowAfternoon, mondayMorning == tomorrowMorning ? nil : mondayMorning]
        let customTime = ScheduledMessageComposerAction(
            title: L10n.Composer.ScheduleMessage.customTime,
            icon: icon,
            showsChevron: true
        ) { [weak self] in
            self?.showScheduledMessageCustomTime()
        }
        return dates.compactMap { $0 }.map { date in
            ScheduledMessageComposerAction(title: formatter.format(date), icon: icon) { [weak self] in
                self?.scheduleMessage(at: date)
            }
        } + [customTime]
    }

    func defaultScheduledMessageErrorText(for error: Error) -> String {
        switch error {
        case is ClientError.ScheduledMessageHasACommand:
            return L10n.ScheduledMessages.Failure.command
        case is ClientError.ScheduledMessageQuotesADeletedMessage:
            return L10n.ScheduledMessages.Failure.quoteDeleted
        case is ClientError.ScheduledMessagesChannelLimitReached:
            return L10n.ScheduledMessages.Failure.channelLimit
        case is ClientError.ScheduledMessagesUserLimitReached:
            return L10n.ScheduledMessages.Failure.userLimit
        default:
            return L10n.ScheduledMessages.Failure.generic
        }
    }

    private func failScheduling(_ error: Error) {
        isSendingMessage = false
        scheduledMessageSheet = nil
        showSnackBar(scheduledMessageErrorText(for: error), icon: images.snackBarError)
        if error is ClientError.ScheduledMessageDoesNotExist {
            editedScheduledMessage?.wrappedValue = nil
        }
    }

    private func loadScheduledMessagesUsage(_ completion: @escaping @MainActor (ScheduledMessagesUsage?) -> Void) {
        channelController.scheduledMessagesUsage { result in
            // Without the usage the view opens with no limit. Scheduling still checks the limits.
            completion(try? result.get())
        }
    }

    private func makeScheduledMessageTimeSheet(
        title: String,
        usage: ScheduledMessagesUsage?
    ) -> ScheduledMessageTimeSheet {
        let resolver = MessageAttachmentPreviewResolver(assets: totalAddedAssets)
        let trimmedText = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        return ScheduledMessageTimeSheet(
            usage: usage,
            preview: ScheduledMessagePreview(
                title: title,
                subtitle: trimmedText.isEmpty ? resolver.previewDescription ?? "" : trimmedText,
                icon: resolver.previewIcon,
                thumbnail: resolver.previewThumbnail
            )
        )
    }
}

// MARK: - Channel Scheduled Messages

struct ChannelScheduledMessages: Equatable {
    let scheduledMessages: [ScheduledMessage]
    let channelCount: Int
    let channelLimit: Int?

    static var empty: Self {
        Self(scheduledMessages: [], channelCount: 0, channelLimit: nil)
    }

    var failedCount: Int {
        scheduledMessages.filter { $0.status == .failed }.count
    }

    var showsChannelLimit: Bool {
        failedCount == 0 && channelLimit.map { channelCount > 0 && channelCount >= $0 } == true
    }
}

extension MessageComposerViewModel {
    func listenToScheduledMessagesChanges() -> AnyCancellable {
        channelController.channelChangePublisher
            .map { _ in () }
            .prepend(())
            .map { [weak self] _ -> ChannelScheduledMessages in
                guard let self, let channel = channelController.channel else {
                    return .empty
                }

                let threadId = messageController?.messageId
                let messages = channel.scheduledMessages
                return ChannelScheduledMessages(
                    scheduledMessages: messages.filter {
                        threadId == nil || $0.message.parentMessageId == threadId
                    },
                    channelCount: messages.filter { $0.status != .failed }.count,
                    channelLimit: channel.config.scheduledMessagesMaxPerChannel
                )
            }
            .removeDuplicates()
            .sink { [weak self] messages in
                self?.channelScheduledMessages = messages
            }
    }

    var canShowScheduledMessagesBanner: Bool {
        !showSuggestionsOverlay
            && recordingState.showsComposer
            && !isEditingScheduledMessage
            && (!channelScheduledMessages.scheduledMessages.isEmpty || channelScheduledMessages.showsChannelLimit)
    }

    /// Shows the scheduled message list, which the banner opens.
    public func showScheduledMessageList() {
        resignFirstResponder()
        scheduledMessageListShown = true
    }

    var scheduledMessageListParentMessageId: MessageId? {
        // The channel-limit banner opens the full list so users can free slots outside the thread.
        (!isEditingScheduledMessage && channelScheduledMessages.showsChannelLimit) ? nil : messageController?.messageId
    }

    func scheduledMessageEventReceived(_ event: any Event) {
        if let id = editedScheduledMessage?.wrappedValue?.id {
            editedScheduledMessageEventReceived(event, id: id)
        } else if let event = event as? ScheduledMessageSentEvent, event.isSentNow, event.cid == channelController.cid {
            showScheduledMessageSent(event)
        }
    }

    private func showScheduledMessageSent(_ event: ScheduledMessageSentEvent) {
        let message = event.scheduledMessage.message
        let isInMessageList: Bool
        if let threadId = messageController?.messageId {
            isInMessageList = message.parentMessageId == threadId
        } else {
            isInMessageList = message.parentMessageId == nil || message.showReplyInChannel
        }
        guard isInMessageList else { return }
        let text = L10n.ScheduledMessages.Snackbar.sent
        let request = JumpToMessageRequest(
            cid: channelController.cid,
            parentMessageId: messageController?.messageId,
            messageId: event.messageId
        )
        let action = SnackBarAction(title: L10n.Composer.ScheduledMessagesBanner.view) {
            NotificationCenter.default.post(name: .jumpToMessageNotification, object: request)
        }
        // Reconnecting can send several scheduled messages in succession.
        if snackBarText != text {
            ComposerAccessibilityAnnouncer.announce(text)
        }
        showSnackBar(text, action: action)
    }
}

// MARK: - Edit

extension MessageComposerViewModel {
    /// A Boolean value indicating whether the composer edits a scheduled message.
    public var isEditingScheduledMessage: Bool {
        editedScheduledMessage?.wrappedValue != nil
    }

    /// A Boolean value indicating whether the edited scheduled message can be saved.
    ///
    /// Saving is disabled while an edit is being submitted, and during or after delivery.
    public var canSaveEditedScheduledMessage: Bool {
        guard let scheduledMessage = editedScheduledMessage?.wrappedValue else { return false }
        return hasContent
            && !isSendingMessage
            && scheduledMessage.status != .sending
            // Saving replaces the attachments, so it waits until the ones of the message are in the composer.
            && !isPopulatingDraft
    }

    // The edited scheduled message is shown as the edited message, and dismissing it ends the edit.
    var editedScheduledMessageAsMessage: Binding<ChatMessage?>? {
        guard let editedScheduledMessage, isEditingScheduledMessage else { return nil }
        return Binding(
            get: { editedScheduledMessage.wrappedValue?.message },
            set: { if $0 == nil { editedScheduledMessage.wrappedValue = nil } }
        )
    }

    /// Loads the scheduled message into a dedicated edit composer. Call once during setup.
    public func fillEditedScheduledMessage() {
        guard let scheduledMessage = editedScheduledMessage?.wrappedValue else { return }
        fillEditedMessage(scheduledMessage.message, scheduled: true)
    }

    /// Saves the edited scheduled message and ends the edit, without waiting for the server. An edit the SDK can't save
    /// on the device stays open with the reason in the snack bar.
    ///
    /// A message the server failed to send, or a failed one whose time has passed, needs a new time, so without
    /// `scheduledAt` the view for picking one opens instead. Its time is kept otherwise. The server can't change a message
    /// it failed to send, so it is scheduled again as a new message, and the failed one is deleted. Changes the server
    /// fails to save show the message as failed in the scheduled message list. A message that was already sent or deleted
    /// meanwhile is removed from it.
    public func saveEditedScheduledMessage(scheduledAt: Date? = nil) {
        guard let scheduledMessage = editedScheduledMessage?.wrappedValue,
              canSaveEditedScheduledMessage else {
            // The message was sent or started sending while the time view was open. The composer shows why.
            if case .reschedule = scheduledMessageSheet {
                scheduledMessageSheet = nil
            }
            return
        }
        if scheduledAt == nil, needsNewScheduledTime(scheduledMessage) {
            guard scheduledMessageSheet == nil else { return }
            loadScheduledMessagesUsage { [weak self, id = scheduledMessage.id] usage in
                guard let self, let message = editedScheduledMessage?.wrappedValue, message.id == id else { return }
                let date = utils.scheduledMessageDateFormatter.format(message.scheduledAt)
                let time = makeScheduledMessageTimeSheet(
                    title: L10n.Composer.ScheduledMessagesBanner.scheduledFor(date),
                    usage: usage
                )
                scheduledMessageSheet = .reschedule(message: message, time: time)
            }
            return
        }
        isSendingMessage = true
        updateEditedScheduledMessage(scheduledMessage, scheduledAt: scheduledAt)
    }

    private func needsNewScheduledTime(_ message: ScheduledMessage) -> Bool {
        guard message.status == .failed else { return false }
        return message.needsNewScheduledMessage || message.scheduledAt <= Date()
    }

    private func updateEditedScheduledMessage(_ scheduledMessage: ScheduledMessage, scheduledAt: Date?) {
        stopPreviewPlaybackIfNeeded()
        clearRemovedMentions()

        let attachments: [AnyAttachmentPayload]
        do {
            attachments = try convertAddedAssetsToPayloads()
        } catch {
            failScheduling(error)
            return
        }

        let message = scheduledMessage.message
        let completion: @MainActor (Result<ScheduledMessage, Error>) -> Void = { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                clearInputData()
                editedScheduledMessage?.wrappedValue = nil
                didSaveScheduledMessage?()
            case let .failure(error):
                failScheduling(error)
            }
        }
        if scheduledMessage.needsNewScheduledMessage {
            scheduleNewMessage(
                replacing: scheduledMessage,
                attachments: attachments,
                scheduledAt: scheduledAt ?? scheduledMessage.scheduledAt
            ) { [weak self] result in
                completion(result)
                guard case .success = result else { return }
                // The edit is saved as the new message, so a failed delete leaves the failed one to be deleted from the list.
                self?.channelController.deleteScheduledMessage(id: scheduledMessage.id)
            }
            return
        }
        if let messageController {
            messageController.updateScheduledReply(
                id: scheduledMessage.id,
                text: messageText,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                showReplyInChannel: showReplyInChannel,
                silent: message.isSilent,
                quotedMessageId: scheduledMessage.quotedMessageId,
                scheduledAt: scheduledAt,
                extraData: message.extraData,
                completion: completion
            )
        } else {
            channelController.updateScheduledMessage(
                id: scheduledMessage.id,
                text: messageText,
                silent: message.isSilent,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                quotedMessageId: scheduledMessage.quotedMessageId,
                scheduledAt: scheduledAt,
                extraData: message.extraData,
                completion: completion
            )
        }
    }

    private func scheduleNewMessage(
        replacing scheduledMessage: ScheduledMessage,
        attachments: [AnyAttachmentPayload],
        scheduledAt: Date,
        completion: @escaping @MainActor (Result<ScheduledMessage, Error>) -> Void
    ) {
        let message = scheduledMessage.message
        if let messageController {
            messageController.scheduleReply(
                text: messageText,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                showReplyInChannel: showReplyInChannel,
                silent: message.isSilent,
                quotedMessageId: scheduledMessage.quotedMessageId,
                scheduledAt: scheduledAt,
                extraData: message.extraData,
                completion: completion
            )
        } else {
            channelController.scheduleMessage(
                text: messageText,
                silent: message.isSilent,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                quotedMessageId: scheduledMessage.quotedMessageId,
                scheduledAt: scheduledAt,
                extraData: message.extraData,
                completion: completion
            )
        }
    }

    private func editedScheduledMessageEventReceived(_ event: any Event, id: String) {
        switch event {
        case let event as ScheduledMessageSentEvent where event.scheduledMessage.id == id:
            if case .reschedule = scheduledMessageSheet {
                scheduledMessageSheet = nil
            }
            editedScheduledMessage?.wrappedValue = nil
            showSnackBar(L10n.Composer.ScheduleMessage.Error.alreadySent, icon: images.snackBarError)
        case let event as ScheduledMessageDeletedEvent where event.scheduledMessage.id == id:
            if case .reschedule = scheduledMessageSheet {
                scheduledMessageSheet = nil
            }
            editedScheduledMessage?.wrappedValue = nil
        case let event as ScheduledMessageUpdatedEvent where event.scheduledMessage.id == id:
            editedScheduledMessage?.wrappedValue = event.scheduledMessage
        case let event as ScheduledMessageFailedEvent where event.scheduledMessage.id == id:
            editedScheduledMessage?.wrappedValue = event.scheduledMessage
        default:
            break
        }
    }
}
