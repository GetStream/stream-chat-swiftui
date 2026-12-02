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
    private(set) var usage: ScheduledMessagesUsage?

    // It is kept while the custom time view is shown, because the composer is cleared before the view is dismissed.
    private(set) var preview = ScheduledMessagePreview(title: "", subtitle: "")

    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    private let channelController: ChatChannelController

    init(channelController: ChatChannelController) {
        self.channelController = channelController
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
        let text = channelController.channel.map {
            utils.scheduledMessagesConfig.validationErrorFormatter.format(error, channel: $0, editing: false)
        }
        return text ?? L10n.Composer.ScheduleMessage.Error.generic
    }
}
