//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import Foundation
import StreamChat

// Holds the state and the logic of scheduled messages for `MessageComposerViewModel`, which forwards its public
// scheduled message members here.
@MainActor final class ScheduledMessageComposerHandler: ObservableObject {
    @Published var actionsShown = false
    @Published var customTimeShown = false
    @Published private(set) var usage: ScheduledMessagesUsage?

    // It is kept while the custom time view is shown, because the composer is cleared before the view is dismissed.
    private(set) var preview = ScheduledMessagePreview(title: "", subtitle: "")

    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    private let channelController: ChatChannelController
    private weak var viewModel: MessageComposerViewModel?

    init(viewModel: MessageComposerViewModel) {
        channelController = viewModel.channelController
        self.viewModel = viewModel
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

    func showActions() {
        guard let viewModel else { return }
        channelController.validateForScheduling(
            text: viewModel.messageText,
            quotedMessageId: viewModel.quotedMessage?.wrappedValue?.id
        ) { [weak self] error in
            guard let self else { return }
            switch error {
            case nil, is ClientError.ScheduledMessagesChannelLimitReached, is ClientError.ScheduledMessagesUserLimitReached:
                showActionsWithUsage()
            case let error?:
                showError(error)
            }
        }
    }

    func showCustomTime() {
        guard let viewModel else { return }
        let resolver = MessageAttachmentPreviewResolver(assets: viewModel.totalAddedAssets)
        let text = viewModel.messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        let title: String
        if let repliedMessage = viewModel.quotedMessage?.wrappedValue ?? viewModel.messageController?.message {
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

    func validate(at date: Date, completion: @escaping @MainActor (Error?) -> Void) {
        guard let viewModel else { return }
        channelController.validateForScheduling(
            text: viewModel.messageText,
            quotedMessageId: viewModel.quotedMessage?.wrappedValue?.id,
            scheduledAt: date,
            completion: completion
        )
    }

    func schedule(at date: Date, silent: Bool, skipPush: Bool, extraData: [String: RawJSON]) {
        guard let viewModel, !viewModel.isSendingMessage else { return }
        viewModel.isSendingMessage = true
        // The view model validates, so that a subclass overriding the validation is asked.
        viewModel.validateForScheduling(at: date) { [weak self] error in
            guard let self else { return }
            if let error {
                fail(error)
            } else {
                scheduleValidated(at: date, silent: silent, skipPush: skipPush, extraData: extraData)
            }
        }
    }

    private func showActionsWithUsage() {
        channelController.scheduledMessagesUsage { [weak self] result in
            guard let self else { return }
            // Without the usage the view opens with no limit. Scheduling still checks the limits.
            usage = try? result.get()
            actionsShown = true
        }
    }

    private func scheduleValidated(at date: Date, silent: Bool, skipPush: Bool, extraData: [String: RawJSON]) {
        guard let viewModel else { return }
        viewModel.stopPreviewPlaybackIfNeeded()
        viewModel.clearRemovedMentions()
        let attachments: [AnyAttachmentPayload]
        do {
            attachments = try viewModel.convertAddedAssetsToPayloads()
        } catch {
            fail(error)
            return
        }

        if let messageController = viewModel.messageController {
            messageController.scheduleReply(
                text: viewModel.messageText,
                attachments: attachments,
                mentionedUserIds: viewModel.mentionedUsers.map(\.id),
                mentionedHere: viewModel.mentionsHere,
                mentionedChannel: viewModel.mentionsChannel,
                mentionedGroupIds: viewModel.mentionedGroups.map(\.id),
                mentionedRoles: Array(viewModel.mentionedRoles),
                showReplyInChannel: viewModel.showReplyInChannel,
                silent: silent,
                quotedMessageId: viewModel.quotedMessage?.wrappedValue?.id,
                skipPush: skipPush,
                scheduledAt: date,
                extraData: extraData
            )
        } else {
            channelController.scheduleMessage(
                text: viewModel.messageText,
                silent: silent,
                attachments: attachments,
                mentionedUserIds: viewModel.mentionedUsers.map(\.id),
                mentionedHere: viewModel.mentionsHere,
                mentionedChannel: viewModel.mentionsChannel,
                mentionedGroupIds: viewModel.mentionedGroups.map(\.id),
                mentionedRoles: Array(viewModel.mentionedRoles),
                quotedMessageId: viewModel.quotedMessage?.wrappedValue?.id,
                skipPush: skipPush,
                scheduledAt: date,
                extraData: extraData
            )
        }

        customTimeShown = false
        actionsShown = false
        viewModel.clearInputData()
        DispatchQueue.main.asyncAfter(deadline: .now() + MessageComposerViewModel.clearTextDelay) { [weak viewModel] in
            viewModel?.quotedMessage?.wrappedValue = nil
        }
        let scheduledAt = utils.scheduledMessagesConfig.dateFormatter.format(date)
        ComposerAccessibilityAnnouncer.announce(L10n.Composer.ScheduleMessage.Accessibility.scheduled(scheduledAt))
    }

    private func fail(_ error: Error) {
        viewModel?.isSendingMessage = false
        customTimeShown = false
        actionsShown = false
        showError(error)
    }

    private func showError(_ error: Error) {
        let text = channelController.channel.map {
            utils.scheduledMessagesConfig.validationErrorFormatter.format(error, channel: $0)
        }
        viewModel?.showErrorSnackBar(text ?? L10n.Composer.ScheduleMessage.Error.generic)
    }
}
