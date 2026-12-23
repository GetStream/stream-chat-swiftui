//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
@testable import StreamChatSwiftUI
import StreamSwiftTestHelpers
import XCTest

@MainActor class MoreChannelActionsView_Tests: StreamChatTestCase {
    func test_moreChannelActionsView_snapshot() {
        // Given
        let channel: ChatChannel = .mockDMChannel(name: "test", ownCapabilities: [.muteChannel])
        let actions = ChannelAction.defaultActions(
            for: .init(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        // When
        let view = MoreChannelActionsView(
            factory: DefaultViewFactory.shared,
            channel: channel,
            channelActions: actions,
            swipedChannelId: .constant(nil),
            onDismiss: {}
        )
        .applyDefaultSize()

        // Then
        AssertSnapshot(view)
    }

    func test_moreChannelActionsView_groupChannel_snapshot() {
        // Given
        let channel: ChatChannel = .mockNonDMChannel(name: "Engineering Team", ownCapabilities: [.muteChannel])
        let actions = ChannelAction.defaultActions(
            for: .init(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        // When
        let view = MoreChannelActionsView(
            factory: DefaultViewFactory.shared,
            channel: channel,
            channelActions: actions,
            swipedChannelId: .constant(nil),
            onDismiss: {}
        )
        .applyDefaultSize()

        // Then
        AssertSnapshot(view)
    }

    func test_moreChannelActionsView_mutedDMChannel_snapshot() {
        // Given
        let muteDetails = MuteDetails(createdAt: .distantPast, updatedAt: nil, expiresAt: nil)
        let channel: ChatChannel = .mockDMChannel(name: "test", ownCapabilities: [.muteChannel], muteDetails: muteDetails)
        let actions = ChannelAction.defaultActions(
            for: .init(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        // When
        let view = MoreChannelActionsView(
            factory: DefaultViewFactory.shared,
            channel: channel,
            channelActions: actions,
            swipedChannelId: .constant(nil),
            onDismiss: {}
        )
        .applyDefaultSize()

        // Then
        AssertSnapshot(view)
    }

    func test_moreChannelActionsView_archivedDMChannel_snapshot() {
        // Given
        let cid = ChannelId(type: .messaging, id: "!members-archived-test")
        let membership = ChatChannelMember.mock(id: .unique, archivedAt: .distantPast)
        let channel: ChatChannel = .mock(cid: cid, name: "test", ownCapabilities: [.muteChannel], membership: membership)
        let actions = ChannelAction.defaultActions(
            for: .init(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        // When
        let view = MoreChannelActionsView(
            factory: DefaultViewFactory.shared,
            channel: channel,
            channelActions: actions,
            swipedChannelId: .constant(nil),
            onDismiss: {}
        )
        .applyDefaultSize()

        // Then
        AssertSnapshot(view)
    }

    func test_moreChannelActionsView_groupWithLeaveConversation_snapshot() {
        // Given
        let channel: ChatChannel = .mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.leaveChannel, .muteChannel]
        )
        let actions = ChannelAction.defaultActions(
            for: .init(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        // When
        let view = MoreChannelActionsView(
            factory: DefaultViewFactory.shared,
            channel: channel,
            channelActions: actions,
            swipedChannelId: .constant(nil),
            onDismiss: {}
        )
        .applyDefaultSize()

        // Then
        AssertSnapshot(view)
    }

    func test_moreChannelActionsView_softUnreadMarkAsUnread_snapshot() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel: ChatChannel = .mockDMChannel(
            name: "test",
            ownCapabilities: [.markRead, .muteChannel, .deleteChannel]
        )
        let actions = ChannelAction.defaultActions(
            for: .init(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        let view = MoreChannelActionsView(
            factory: DefaultViewFactory.shared,
            channel: channel,
            channelActions: actions,
            swipedChannelId: .constant(nil),
            onDismiss: {}
        )
        .applyDefaultSize()

        AssertSnapshot(view)
    }

    func test_moreChannelActionsView_softUnreadMarkAsRead_snapshot() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel: ChatChannel = .mock(
            cid: .init(type: .messaging, id: "!members-soft-unread-snapshot"),
            name: "test",
            ownCapabilities: [.markRead, .muteChannel, .deleteChannel],
            unreadCount: .noUnread,
            isSoftUnread: true
        )
        let actions = ChannelAction.defaultActions(
            for: .init(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        let view = MoreChannelActionsView(
            factory: DefaultViewFactory.shared,
            channel: channel,
            channelActions: actions,
            swipedChannelId: .constant(nil),
            onDismiss: {}
        )
        .applyDefaultSize()

        AssertSnapshot(view)
    }
}
