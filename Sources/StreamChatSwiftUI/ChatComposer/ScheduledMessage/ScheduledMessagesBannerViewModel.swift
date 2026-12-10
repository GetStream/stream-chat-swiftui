//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation

@MainActor struct ScheduledMessagesBannerViewModel {
    let channelScheduledMessages: ChannelScheduledMessages

    var text: String {
        let failedCount = channelScheduledMessages.failedCount
        if failedCount > 0 {
            return L10n.Composer.ScheduledMessagesBanner.failed(failedCount)
        }
        if let channelLimit = channelScheduledMessages.channelLimit, channelScheduledMessages.showsChannelLimit {
            return L10n.Composer.ScheduledMessagesBanner.limit(channelScheduledMessages.channelCount, channelLimit)
        }
        if channelScheduledMessages.scheduledMessages.count == 1,
           let scheduledMessage = channelScheduledMessages.scheduledMessages.first {
            let formatter = InjectedValues[\.utils].scheduledMessageDateFormatter
            return L10n.Composer.ScheduledMessagesBanner.scheduledFor(formatter.format(scheduledMessage.scheduledAt))
        }
        return L10n.Composer.ScheduledMessagesBanner.count(channelScheduledMessages.scheduledMessages.count)
    }

    var buttonTitle: String {
        return channelScheduledMessages.failedCount == 1
            || (!channelScheduledMessages.showsChannelLimit && channelScheduledMessages.scheduledMessages.count == 1)
            ? L10n.Composer.ScheduledMessagesBanner.view
            : L10n.Composer.ScheduledMessagesBanner.viewAll
    }

    var isFailed: Bool {
        channelScheduledMessages.failedCount > 0
    }
}
