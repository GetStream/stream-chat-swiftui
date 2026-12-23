//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
import XCTest

@MainActor class MoreChannelActionsViewModel_Tests: StreamChatTestCase {
    @Injected(\.images) var images

    func test_moreActionsVM_membersLoaded() throws {
        // Given
        let currentUserId = try XCTUnwrap(streamChat?.chatClient.currentUserId)
        let memberId: String = .unique
        let viewModel = makeMoreActionsViewModel(
            members: [
                .mock(id: memberId, isOnline: true),
                .mock(id: currentUserId, isOnline: true)
            ]
        )

        // When
        let members = viewModel.members

        // Then
        XCTAssert(members.count == 2)
        XCTAssert(members.map(\.id) == [memberId, currentUserId])
    }

    func test_moreActionsVM_chatHeaderInfo() {
        // Given
        let viewModel = makeMoreActionsViewModel()

        // When
        let title = viewModel.chatName
        let subtitle = viewModel.subtitleText

        // Then
        XCTAssert(title == "test")
        XCTAssert(subtitle == "Online")
    }

    // MARK: - DefaultChannelActions - DM channel tests

    func test_defaultActions_dmChannel_hasCorrectDefaultActions() {
        // Given - default ownCapabilities has no deleteChannel
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            ownCapabilities: [.sendMessage, .uploadFile, .muteChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then - viewInfo, muteUser
        XCTAssertEqual(actions.count, 2)
        XCTAssertEqual(actions[0].title, L10n.Alert.Actions.viewInfoTitle)
        XCTAssertEqual(actions[1].title, L10n.Alert.Actions.muteUser)
    }

    func test_defaultActions_dmChannel_withDeleteCapability_hasDeleteAction() {
        // Given
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            ownCapabilities: [.sendMessage, .deleteChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertTrue(actions.contains(where: { $0.title == L10n.Alert.Actions.deleteChannelTitle }))
        XCTAssertEqual(actions.last?.title, L10n.Alert.Actions.deleteChannelTitle)
    }

    func test_defaultActions_dmChannel_withOtherMember_hasBlockAction() {
        // Given
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            lastActiveMembers: [.mock(id: .unique, isOnline: true)]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertTrue(actions.contains(where: { $0.title == L10n.Alert.Actions.blockUser }))
    }

    func test_defaultActions_dmChannel_whenUserBlockingDisabled_hidesBlockAction() {
        // Given
        streamChat = StreamChat(
            chatClient: chatClient,
            utils: .init(messageListConfig: .init(userBlockingEnabled: false))
        )
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            lastActiveMembers: [.mock(id: .unique, isOnline: true)]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.blockUser }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.unblockUser }))
    }

    func test_defaultActions_dmChannel_withoutMuteCapability_hidesMuteAction() {
        // Given
        let channel = ChatChannel.mockDMChannel(name: "test")

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.muteUser }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.unmuteUser }))
    }

    func test_defaultActions_mutedDMChannel_showsUnmuteUser() {
        // Given
        let muteDetails = MuteDetails(createdAt: .distantPast, updatedAt: nil, expiresAt: nil)
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            ownCapabilities: [.sendMessage, .uploadFile, .muteChannel],
            muteDetails: muteDetails
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertTrue(actions.contains(where: { $0.title == L10n.Alert.Actions.unmuteUser }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.muteUser }))
    }

    func test_defaultActions_archivedDMChannel_showsUnarchiveConversation() {
        // Given
        let cid = ChannelId(type: .messaging, id: "!members-archived-unit-test")
        let membership = ChatChannelMember.mock(id: .unique, archivedAt: .distantPast)
        let channel = ChatChannel.mock(cid: cid, name: "test", membership: membership)

        // When
        let actions = makeActions(for: channel)

        // Then - archive action removed; neither archive nor unarchive should appear
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.unarchiveConversation }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.archiveConversation }))
    }

    // MARK: - DefaultChannelActions - Group channel tests

    func test_defaultActions_groupChannel_hasCorrectDefaultActions() {
        // Given - default ownCapabilities has no deleteChannel or leaveChannel
        let channel = ChatChannel.mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .uploadFile, .muteChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then - viewInfo, muteChannel
        XCTAssertEqual(actions.count, 2)
        XCTAssertEqual(actions[0].title, L10n.Alert.Actions.viewInfoTitle)
        XCTAssertEqual(actions[1].title, L10n.Alert.Actions.muteChannel)
    }

    func test_defaultActions_groupChannel_withoutMuteCapability_hidesMuteAction() {
        // Given
        let channel = ChatChannel.mockNonDMChannel(name: "Engineering Team")

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertEqual(actions.count, 1)
        XCTAssertEqual(actions[0].title, L10n.Alert.Actions.viewInfoTitle)
    }

    func test_defaultActions_groupChannel_withDeleteCapability_hasDeleteAction() {
        // Given
        let channel = ChatChannel.mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .deleteChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertTrue(actions.contains(where: { $0.title == L10n.Alert.Actions.deleteChannelTitle }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.leaveConversation }))
    }

    func test_defaultActions_groupChannel_withLeaveCapability_showsLeaveConversation() {
        // Given
        let channel = ChatChannel.mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .leaveChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertTrue(actions.contains(where: { $0.title == L10n.Alert.Actions.leaveConversation }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.deleteChannelTitle }))
    }

    func test_defaultActions_groupChannel_deletePreferredOverLeave() {
        // Given - both capabilities present, delete takes priority
        let channel = ChatChannel.mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .deleteChannel, .leaveChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        XCTAssertTrue(actions.contains(where: { $0.title == L10n.Alert.Actions.deleteChannelTitle }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.leaveConversation }))
    }

    // MARK: - DefaultChannelActions - Destructive flag tests

    func test_defaultActions_deleteAction_isDestructive() {
        // Given
        let channel = ChatChannel.mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .deleteChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        let deleteAction = actions.first(where: { $0.title == L10n.Alert.Actions.deleteChannelTitle })
        XCTAssertNotNil(deleteAction)
        XCTAssertTrue(deleteAction?.isDestructive == true)
    }

    func test_defaultActions_leaveAction_isDestructive() {
        // Given
        let channel = ChatChannel.mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .leaveChannel]
        )

        // When
        let actions = makeActions(for: channel)

        // Then
        let leaveAction = actions.first(where: { $0.title == L10n.Alert.Actions.leaveConversation })
        XCTAssertNotNil(leaveAction)
        XCTAssertTrue(leaveAction?.isDestructive == true)
    }

    // MARK: - DefaultChannelActions - Soft unread tests

    func test_defaultActions_dmChannel_whenSoftUnreadDisabled_hidesMarkUnreadAction() {
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            ownCapabilities: [.sendMessage, .markRead, .muteChannel]
        )

        let actions = makeActions(for: channel)

        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.markAsUnread }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.markAsRead }))
    }

    func test_defaultActions_dmChannel_whenSoftUnreadEnabledAndRead_showsMarkAsUnreadAfterViewInfo() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            ownCapabilities: [.sendMessage, .markRead, .muteChannel]
        )

        let actions = makeActions(for: channel)

        XCTAssertEqual(actions.map(\.title), [
            L10n.Alert.Actions.viewInfoTitle,
            L10n.Alert.Actions.markAsUnread,
            L10n.Alert.Actions.muteUser
        ])
        XCTAssertEqual(actions[1].iconName, "app.badge")
        XCTAssertFalse(actions[1].isDestructive)
        XCTAssertNil(actions[1].confirmationPopup)
    }

    func test_defaultActions_dmChannel_whenSoftUnreadEnabledAndSoftUnread_showsMarkAsRead() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel = ChatChannel.mock(
            cid: .init(type: .messaging, id: "!members-soft-unread-test"),
            name: "test",
            ownCapabilities: [.sendMessage, .markRead, .muteChannel],
            unreadCount: .noUnread,
            isSoftUnread: true
        )

        let actions = makeActions(for: channel)

        XCTAssertEqual(actions.map(\.title), [
            L10n.Alert.Actions.viewInfoTitle,
            L10n.Alert.Actions.markAsRead,
            L10n.Alert.Actions.muteUser
        ])
        XCTAssertEqual(actions[1].iconName, "checkmark.square")
        XCTAssertFalse(actions[1].isDestructive)
        XCTAssertNil(actions[1].confirmationPopup)
    }

    func test_defaultActions_dmChannel_whenSoftUnreadEnabledAndHasUnreadCount_showsMarkAsRead() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            ownCapabilities: [.sendMessage, .markRead, .muteChannel],
            unreadCount: .mock(messages: 2)
        )

        let actions = makeActions(for: channel)

        XCTAssertTrue(actions.contains(where: { $0.title == L10n.Alert.Actions.markAsRead }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.markAsUnread }))
    }

    func test_defaultActions_dmChannel_whenSoftUnreadEnabledWithoutMarkReadCapability_hidesAction() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            ownCapabilities: [.sendMessage, .muteChannel]
        )

        let actions = makeActions(for: channel)

        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.markAsUnread }))
        XCTAssertFalse(actions.contains(where: { $0.title == L10n.Alert.Actions.markAsRead }))
    }

    func test_defaultActions_groupChannel_whenSoftUnreadEnabledAndRead_showsMarkAsUnreadAfterViewInfo() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel = ChatChannel.mockNonDMChannel(
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .markRead, .muteChannel]
        )

        let actions = makeActions(for: channel)

        XCTAssertEqual(actions.map(\.title), [
            L10n.Alert.Actions.viewInfoTitle,
            L10n.Alert.Actions.markAsUnread,
            L10n.Alert.Actions.muteChannel
        ])
    }

    func test_defaultActions_groupChannel_whenSoftUnreadEnabledAndSoftUnread_showsMarkAsRead() {
        streamChat?.utils.channelListConfig.isSoftUnreadEnabled = true
        let channel = ChatChannel.mock(
            cid: .init(type: .messaging, id: "group-soft-unread-test"),
            name: "Engineering Team",
            ownCapabilities: [.sendMessage, .markRead, .muteChannel],
            unreadCount: .noUnread,
            isSoftUnread: true
        )

        let actions = makeActions(for: channel)

        XCTAssertEqual(actions.map(\.title), [
            L10n.Alert.Actions.viewInfoTitle,
            L10n.Alert.Actions.markAsRead,
            L10n.Alert.Actions.muteChannel
        ])
    }

    // MARK: - private

    private func makeActions(for channel: ChatChannel) -> [ChannelAction] {
        ChannelAction.defaultActions(
            for: SupportedMoreChannelActionsOptions(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )
    }

    private func makeMoreActionsViewModel(
        members: [ChatChannelMember] = []
    ) -> MoreChannelActionsViewModel {
        var channelMembers = [ChatChannelMember]()
        if !members.isEmpty {
            channelMembers = members
        } else {
            channelMembers = [.mock(id: .unique, isOnline: true)]
        }
        let channel = ChatChannel.mockDMChannel(
            name: "test",
            lastActiveMembers: channelMembers
        )

        let channelActions = ChannelAction.defaultActions(
            for: SupportedMoreChannelActionsOptions(
                channel: channel,
                onDismiss: {},
                onError: { _ in }
            )
        )

        let moreActionsVM = MoreChannelActionsViewModel(
            channel: channel,
            channelActions: channelActions
        )

        return moreActionsVM
    }
}
