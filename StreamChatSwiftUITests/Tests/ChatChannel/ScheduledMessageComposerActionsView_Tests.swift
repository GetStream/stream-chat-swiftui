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

        // When
        let view = NavigationContainerView {
            ScheduledMessageComposerActionsView(actions: Array(actions), reachedLimit: nil, onDismiss: {})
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
        let allActions = ScheduledMessageComposerAction.defaultActions(for: .init(channel: .mock(cid: .unique), onSchedule: { _ in }, onCustomTime: {}))
        let actions = allActions.prefix(2) + allActions.suffix(1)

        // When
        let view = NavigationContainerView {
            ScheduledMessageComposerActionsView(actions: Array(actions), reachedLimit: 10, onDismiss: {})
                .fittingSheetHeight()
        }
        .frame(width: size.width, height: size.height)

        // Then
        assertSnapshotWithoutVisualEffects(view, size: size)
    }
}
