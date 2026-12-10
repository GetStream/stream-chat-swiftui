//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class ScheduledMessageListActionsView_Tests: StreamChatTestCase {
    // MARK: - Snapshots

    func test_scheduledMessageListActionsView_scheduled() {
        AssertSnapshot(makeView(), size: size)
    }

    // MARK: - Helpers

    private var size: CGSize {
        CGSize(width: defaultScreenSize.width, height: 200)
    }

    private func makeView() -> some View {
        ScheduledMessageListActionsView(factory: DefaultViewFactory.shared, actions: actions())
            .frame(width: size.width, height: size.height)
    }

    private func actions() -> [ScheduledMessageListAction] {
        let images = InjectedValues[\.images]
        return [
            ScheduledMessageListAction(
                id: ScheduledMessageListActionId.edit,
                title: L10n.ScheduledMessages.Actions.edit,
                icon: images.messageActionEdit
            ) {},
            ScheduledMessageListAction(
                id: ScheduledMessageListActionId.reschedule,
                title: L10n.ScheduledMessages.Actions.reschedule,
                icon: images.messageActionReschedule
            ) {},
            ScheduledMessageListAction(
                id: ScheduledMessageListActionId.sendNow,
                title: L10n.ScheduledMessages.Actions.sendNow,
                icon: images.composerSend
            ) {},
            ScheduledMessageListAction(
                id: ScheduledMessageListActionId.delete,
                title: L10n.Alert.Actions.delete,
                icon: images.messageActionDelete,
                destructive: true
            ) {}
        ]
    }
}
