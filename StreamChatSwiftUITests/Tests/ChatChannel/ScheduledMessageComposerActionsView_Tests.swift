//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
import StreamChatCommonUI
@testable import StreamChatSwiftUI
import StreamSwiftTestHelpers
import XCTest

@MainActor final class ScheduledMessageComposerActionsView_Tests: StreamChatTestCase {
    func test_scheduledMessageComposerActionsView_snapshot() {
        // Given
        let size = CGSize(width: defaultScreenSize.width, height: 250)
        streamChat?.utils.scheduledMessagesConfig.dateFormatter = DefaultScheduledMessageDateFormatter(locale: Locale(identifier: "en_US"))
        // The Monday action depends on the weekday, so only the actions for tomorrow and the custom time are shown.
        let actions = makeActions()
        let usage = ScheduledMessagesUsage(channelCount: 9, channelLimit: 10, userCount: 100, userLimit: 100)

        // When
        let view = NavigationContainerView {
            ScheduledMessageComposerActionsView(actions: actions, usage: usage, onDismiss: {})
                .fittingSheetHeight()
        }
        .frame(width: size.width, height: size.height)

        // Then
        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_scheduledMessageComposerActionsView_whenTheLimitIsReached_snapshot() {
        // Given
        let size = CGSize(width: defaultScreenSize.width, height: 250)
        streamChat?.utils.scheduledMessagesConfig.dateFormatter = DefaultScheduledMessageDateFormatter(locale: Locale(identifier: "en_US"))
        let actions = makeActions()
        let usage = ScheduledMessagesUsage(channelCount: 10, channelLimit: 10, userCount: 10, userLimit: 100)

        // When
        let view = NavigationContainerView {
            ScheduledMessageComposerActionsView(actions: actions, usage: usage, onDismiss: {})
                .fittingSheetHeight()
        }
        .frame(width: size.width, height: size.height)

        // Then
        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    // MARK: - private

    private func makeActions() -> [ScheduledMessageComposerAction] {
        let formatter = InjectedValues[\.utils].scheduledMessagesConfig.dateFormatter
        let icon = InjectedValues[\.images].scheduleMessageTime
        let dates = [Date.tomorrowMorning, Date.tomorrowAfternoon].compactMap { $0 }
        return dates.map { ScheduledMessageComposerAction(title: formatter.format($0), icon: icon) {} }
            + [ScheduledMessageComposerAction(title: L10n.Composer.ScheduleMessage.customTime, icon: icon, showsChevron: true) {}]
    }
}
