//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import Foundation
import StreamChat

/// Holds the scheduled message state of `MessageComposerViewModel` and works out what the composer shows. The view
/// model runs the actions that need the content of the composer and passes its values here.
@MainActor final class ScheduledMessageComposerHandler: ObservableObject {
    @Published var actionsShown = false
    @Published var customTimeShown = false
    @Published var listShown = false
    @Published private(set) var usage: ScheduledMessagesUsage?
    @Published private(set) var bannerState: ScheduledMessagesBannerState? {
        didSet {
            // A message that fails at its send time is only shown in the banner otherwise.
            guard case let .failed(count) = bannerState else { return }
            if case let .failed(oldCount) = oldValue, oldCount >= count { return }
            ComposerAccessibilityAnnouncer.announce(L10n.Composer.ScheduledMessagesBanner.failed(count))
        }
    }

    // It is kept while the custom time view is shown, because the composer is cleared before the view is dismissed.
    private(set) var preview = ScheduledMessagePreview(title: "", subtitle: "")

    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    private let channelController: ChatChannelController
    // The thread of the composer, `nil` in the channel.
    var threadId: MessageId?
    private var sentMessageId: MessageId?

    init(channelController: ChatChannelController, threadId: MessageId?) {
        self.channelController = channelController
        self.threadId = threadId
        bannerState = makeBannerState()
    }

    // MARK: - Scheduling

    var canSchedule: Bool {
        channelController.channel?.canScheduleMessage ?? false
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
        let resolver = MessageAttachmentPreviewResolver(assets: assets)
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let title: String
        if let repliedMessage {
            title = L10n.Composer.Quoted.replyTo(repliedMessage.author.name ?? repliedMessage.author.id)
        } else {
            let channelName = channelController.channel.flatMap {
                utils.channelNameFormatter.format(channel: $0, forCurrentUserId: chatClient.currentUserId)
            }
            title = L10n.Composer.ScheduleMessage.Preview.messageTo(channelName ?? "")
        }
        preview = ScheduledMessagePreview(
            title: title,
            subtitle: text.isEmpty ? resolver.previewDescription ?? "" : text,
            icon: resolver.previewIcon,
            thumbnail: resolver.previewThumbnail
        )
        customTimeShown = true
    }

    func messageScheduled(at date: Date) {
        hideViews()
        let scheduledAt = utils.scheduledMessagesConfig.dateFormatter.format(date)
        ComposerAccessibilityAnnouncer.announce(L10n.Composer.ScheduleMessage.Accessibility.scheduled(scheduledAt))
    }

    /// Hides the views for scheduling and returns the error text.
    func schedulingFailed(_ error: Error) -> String {
        hideViews()
        return errorText(for: error)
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
    }

    private func errorText(for error: Error) -> String {
        utils.scheduledMessagesConfig.failureFormatter.format(error, channel: channelController.channel, editing: false)
    }

    // MARK: - Banner

    var listParentMessageId: MessageId? {
        if case .limitReached = bannerState {
            return nil
        }
        return threadId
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
        if let event = event as? ScheduledMessageSentEvent, event.isSentNow, event.cid == channelController.cid {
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
        guard let channel = channelController.channel else { return nil }
        let scheduledMessages = channel.scheduledMessages.filter {
            threadId == nil || $0.message.parentMessageId == threadId
        }
        let pending = scheduledMessages.filter { $0.status != .failed }
        if pending.count < scheduledMessages.count {
            return .failed(count: scheduledMessages.count - pending.count)
        }
        // Failed messages show without the capability too, for example in a frozen channel, so they stay reachable.
        guard channel.canScheduleMessage else { return nil }
        // The limit is for the whole channel, also in a thread.
        let channelCount = channel.scheduledMessages.filter { $0.status != .failed }.count
        if let limit = channel.config.scheduledMessagesMaxPerChannel, channelCount > 0, channelCount >= limit {
            return .limitReached(count: channelCount, limit: limit)
        }
        if pending.count > 1 {
            return .multiple(count: pending.count)
        }
        return pending.first.map { .single(scheduledAt: $0.scheduledAt) }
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
}

extension ScheduledMessageComposerHandler {
    /// What the composer shows for an event of a scheduled message.
    enum EventNotice {
        /// A scheduled message of the message list was sent.
        case sent
    }
}
