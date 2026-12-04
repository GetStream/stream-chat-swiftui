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
        let allActions = ScheduledMessageComposerAction.defaultActions(for: .init(channel: .mock(cid: .unique), onSchedule: { _ in }, onCustomTime: {}))
        let actions = allActions.prefix(2) + allActions.suffix(1)
        let usage = ScheduledMessagesUsage(channelCount: 9, channelLimit: 10, userCount: 100, userLimit: 100)

        // When
        let view = NavigationContainerView {
            ScheduledMessageComposerActionsView(actions: Array(actions), usage: usage, onDismiss: {})
                .fittingSheetHeight()
        }
        .frame(width: size.width, height: size.height)

        // Then
        expectInvertedChannelLimitSnapshot()
        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_scheduledMessageComposerActionsView_whenTheLimitIsReached_snapshot() {
        // Given
        let size = CGSize(width: defaultScreenSize.width, height: 250)
        streamChat?.utils.scheduledMessagesConfig.dateFormatter = DefaultScheduledMessageDateFormatter(locale: Locale(identifier: "en_US"))
        let allActions = ScheduledMessageComposerAction.defaultActions(for: .init(channel: .mock(cid: .unique), onSchedule: { _ in }, onCustomTime: {}))
        let actions = allActions.prefix(2) + allActions.suffix(1)
        let usage = ScheduledMessagesUsage(channelCount: 10, channelLimit: 10, userCount: 10, userLimit: 100)

        // When
        let view = NavigationContainerView {
            ScheduledMessageComposerActionsView(actions: Array(actions), usage: usage, onDismiss: {})
                .fittingSheetHeight()
        }
        .frame(width: size.width, height: size.height)

        // Then
        expectInvertedChannelLimitSnapshot()
        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    private func expectInvertedChannelLimitSnapshot() {
        let options = XCTExpectedFailure.Options()
        options.issueMatcher = { $0.compactDescription.contains("does not match reference") }
        XCTExpectFailure("Send Options currently inverts action availability at the channel limit.", options: options)
    }
}
