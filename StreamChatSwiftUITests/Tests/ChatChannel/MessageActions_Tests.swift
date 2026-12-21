//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor class MessageActions_Tests: StreamChatTestCase {
    func test_messageActions_currentUserDefault() {
        // Given
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            isSentByCurrentUser: true
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 6)
        XCTAssert(messageActions[0].title == "Reply")
        XCTAssert(messageActions[1].title == "Thread Reply")
        XCTAssert(messageActions[2].title == "Pin to conversation")
        XCTAssert(messageActions[3].title == "Copy Message")
        XCTAssert(messageActions[4].title == "Edit Message")
        XCTAssert(messageActions[5].title == "Delete Message")
    }

    func test_messageActions_otherUserDefault() {
        // Given
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            isSentByCurrentUser: false
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 7)
        XCTAssert(messageActions[0].title == "Reply")
        XCTAssert(messageActions[1].title == "Thread Reply")
        XCTAssert(messageActions[2].title == "Pin to conversation")
        XCTAssert(messageActions[3].title == "Copy Message")
        XCTAssert(messageActions[4].title == "Mark Unread")
        XCTAssert(messageActions[5].title == "Mute User")
        XCTAssert(messageActions[6].title == "Block User")
    }

    func test_messageActions_partOfThread() {
        // Given
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            parentMessageId: .unique,
            showReplyInChannel: false,
            isSentByCurrentUser: false
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssertEqual(messageActions.count, 5)
        XCTAssertEqual(messageActions[0].title, "Reply")
        XCTAssertEqual(messageActions[1].title, "Pin to conversation")
        XCTAssertEqual(messageActions[2].title, "Copy Message")
        XCTAssertEqual(messageActions[3].title, "Mute User")
        XCTAssertEqual(messageActions[4].title, "Block User")
    }

    func test_messageActions_partOfThreadButAlsoInChannel() {
        // Given
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            parentMessageId: .unique,
            showReplyInChannel: true,
            isSentByCurrentUser: false
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssertEqual(messageActions.count, 6)
        XCTAssertEqual(messageActions[0].title, "Reply")
        XCTAssertEqual(messageActions[1].title, "Pin to conversation")
        XCTAssertEqual(messageActions[2].title, "Copy Message")
        XCTAssertEqual(messageActions[3].title, "Mark Unread")
        XCTAssertEqual(messageActions[4].title, "Mute User")
        XCTAssertEqual(messageActions[5].title, "Block User")
    }

    func test_messageActions_rootOfThreadButAlsoInChannel() {
        // Given
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            parentMessageId: .unique,
            showReplyInChannel: true,
            replyCount: 3,
            isSentByCurrentUser: false
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssertEqual(messageActions.count, 6)
        XCTAssertEqual(messageActions[0].title, "Reply")
        XCTAssertEqual(messageActions[1].title, "Pin to conversation")
        XCTAssertEqual(messageActions[2].title, "Copy Message")
        XCTAssertEqual(messageActions[3].title, "Mark Unread")
        XCTAssertEqual(messageActions[4].title, "Mute User")
        XCTAssertEqual(messageActions[5].title, "Block User")
    }

    func test_messageActions_otherUserDefaultReadEventsDisabled() {
        // Given
        let channel = ChatChannel.mockDMChannel(ownCapabilities: [.sendMessage, .uploadFile, .pinMessage])
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            isSentByCurrentUser: false
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 6)
        XCTAssert(messageActions[0].title == "Reply")
        XCTAssert(messageActions[1].title == "Thread Reply")
        XCTAssert(messageActions[2].title == "Pin to conversation")
        XCTAssert(messageActions[3].title == "Copy Message")
        XCTAssert(messageActions[4].title == "Mute User")
        XCTAssertEqual(messageActions[5].title, "Block User")
    }

    func test_messageActions_otherUserDefaultBlockingEnabled() {
        // Given
        streamChat = StreamChat(
            chatClient: chatClient,
            utils: .init(messageListConfig: .init(userBlockingEnabled: true))
        )
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            isSentByCurrentUser: false
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 7)
        XCTAssert(messageActions[0].title == "Reply")
        XCTAssert(messageActions[1].title == "Thread Reply")
        XCTAssert(messageActions[2].title == "Pin to conversation")
        XCTAssert(messageActions[3].title == "Copy Message")
        XCTAssert(messageActions[4].title == "Mark Unread")
        XCTAssert(messageActions[5].title == "Mute User")
        XCTAssert(messageActions[6].title == "Block User")
    }

    func test_messageActions_currentUserPinned() {
        // Given
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            isSentByCurrentUser: true,
            pinDetails:
            MessagePinDetails(
                pinnedAt: Date(),
                pinnedBy: .mock(id: .unique),
                expiresAt: nil
            )
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 6)
        XCTAssert(messageActions[0].title == "Reply")
        XCTAssert(messageActions[1].title == "Thread Reply")
        XCTAssert(messageActions[2].title == "Unpin from conversation")
        XCTAssert(messageActions[3].title == "Copy Message")
        XCTAssert(messageActions[4].title == "Edit Message")
        XCTAssert(messageActions[5].title == "Delete Message")
    }

    func test_messageActions_messageNotSent() {
        // Given
        let channel = mockDMChannel
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            localState: .sendingFailed
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 3)
        XCTAssert(messageActions[0].title == "Resend")
        XCTAssert(messageActions[1].title == "Edit Message")
        XCTAssert(messageActions[2].title == "Delete Message")
    }

    func test_messageActions_attachmentFailure() {
        // Given
        let channel = mockDMChannel
        let attachments = [
            ChatMessageImageAttachment.mock(
                id: .unique,
                localState: .uploadingFailed
            )
            .asAnyAttachment
        ]
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            attachments: attachments,
            localState: .pendingSend
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 2)
        XCTAssert(messageActions[0].title == "Edit Message")
        XCTAssert(messageActions[1].title == "Delete Message")
    }
    
    func test_messageActions_bouncedMessage() {
        // Given
        let channel = mockDMChannel
        let moderationDetails = MessageModerationDetails(
            originalText: "Some text",
            action: .bounce,
            blocklistsMatched: nil,
            textHarms: nil,
            imageHarms: nil,
            semanticFilterMatched: nil,
            platformCircumvented: false
        )
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            isBounced: true,
            moderationsDetails: moderationDetails
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(messageActions.count == 4)
        XCTAssert(messageActions[0].title == "Message was bounced")
        XCTAssert(messageActions[1].title == "Resend")
        XCTAssert(messageActions[2].title == "Edit Message")
        XCTAssert(messageActions[3].title == "Delete Message")
    }

    func test_messageActions_giphyMessage_shouldNotContainEditActtion() throws {
        // Given
        let channel = mockDMChannel
        let message = try ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            attachments: [
                .dummy(
                    type: .giphy,
                    payload: JSONEncoder().encode(GiphyAttachmentPayload(
                        title: "Test",
                        previewURL: URL(string: "Url")!
                    ))
                )
            ],
            isSentByCurrentUser: true
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssertEqual(messageActions.count, 5)
        XCTAssertEqual(messageActions[0].title, "Reply")
        XCTAssertEqual(messageActions[1].title, "Thread Reply")
        XCTAssertEqual(messageActions[2].title, "Pin to conversation")
        XCTAssertEqual(messageActions[3].title, "Copy Message")
        XCTAssertEqual(messageActions[4].title, "Delete Message")
    }
    
    func test_messageActions_currentUser_editingDisabledWhenNoUpdateCapabilities() {
        // Given
        let channel = ChatChannel.mockDMChannel(ownCapabilities: [])
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            isSentByCurrentUser: true
        )
        
        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )
        
        // Then
        XCTAssertFalse(messageActions.contains(where: { $0.title == "Edit Message" }))
    }
    
    func test_messageActions_otherUser_editingEnabledWhenUpdateAnyMessageCapability() {
        // Given
        let channel = ChatChannel.mockDMChannel(ownCapabilities: [.updateAnyMessage])
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            isSentByCurrentUser: false
        )
        
        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )
        
        // Then
        XCTAssertTrue(messageActions.contains(where: { $0.title == "Edit Message" }))
    }
    
    func test_messageActions_otherUser_deletingEnabledWhenDeleteAnyMessageCapability() {
        // Given
        let channel = ChatChannel.mockDMChannel(ownCapabilities: [.deleteAnyMessage])
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            isSentByCurrentUser: false
        )
        
        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )
        
        // Then
        XCTAssertTrue(messageActions.contains(where: { $0.title == "Delete Message" }))
    }

    // MARK: - MessageActionsResolver Tests
    
    func test_messageActionsResolver_markUnreadAction() {
        // Given
        let message = ChatMessage.mock(id: "test-message-id", cid: .unique, text: "Test message")
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let resolver = MessageActionsResolver()
        let actionInfo = MessageActionInfo(message: message, identifier: MessageActionId.markUnread)
        
        // When
        resolver.resolveMessageAction(info: actionInfo, viewModel: viewModel)
        
        // Then
        XCTAssertEqual(viewModel.firstUnreadMessageId, message.messageId)
        XCTAssertTrue(viewModel.currentUserMarkedMessageUnread)
        XCTAssertEqual(viewModel.scrolledId, message.messageId)
        XCTAssertEqual(viewModel.skipHighlightMessageId, message.messageId)
        XCTAssertFalse(viewModel.reactionsShown)
    }
    
    func test_messageActionsResolver_inlineReplyAction() {
        // Given
        let message = ChatMessage.mock(id: "test-message-id", cid: .unique, text: "Test message")
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let resolver = MessageActionsResolver()
        let actionInfo = MessageActionInfo(message: message, identifier: "inlineReply")
        
        // When
        resolver.resolveMessageAction(info: actionInfo, viewModel: viewModel)
        
        // Then
        XCTAssertEqual(viewModel.quotedMessage, message)
        XCTAssertNil(viewModel.editedMessage)
        XCTAssertFalse(viewModel.reactionsShown)
    }
    
    func test_messageActionsResolver_editAction() {
        // Given
        let message = ChatMessage.mock(id: "test-message-id", cid: .unique, text: "Test message")
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let resolver = MessageActionsResolver()
        let actionInfo = MessageActionInfo(message: message, identifier: "edit")
        
        // When
        resolver.resolveMessageAction(info: actionInfo, viewModel: viewModel)
        
        // Then
        XCTAssertEqual(viewModel.editedMessage, message)
        XCTAssertNil(viewModel.quotedMessage)
        XCTAssertFalse(viewModel.reactionsShown)
    }
    
    func test_messageActionsResolver_unknownAction() {
        // Given
        let message = ChatMessage.mock(id: "test-message-id", cid: .unique, text: "Test message")
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let resolver = MessageActionsResolver()
        let actionInfo = MessageActionInfo(message: message, identifier: "unknown")
        
        // When
        resolver.resolveMessageAction(info: actionInfo, viewModel: viewModel)
        
        // Then
        XCTAssertNil(viewModel.quotedMessage)
        XCTAssertNil(viewModel.editedMessage)
        XCTAssertNil(viewModel.firstUnreadMessageId)
        XCTAssertFalse(viewModel.currentUserMarkedMessageUnread)
        XCTAssertFalse(viewModel.reactionsShown)
    }
    
    func test_messageActions_otherUser_whenAuthorIsMuted_offersUnmute() throws {
        // Given
        let author = ChatUser.mock(id: .unique)
        try setCurrentUser(mutedUserIds: [author.id])

        // When
        let actionIds = moderationActionIds(forMessageFrom: author)

        // Then
        XCTAssertTrue(actionIds.contains(MessageActionId.unmute))
        XCTAssertFalse(actionIds.contains(MessageActionId.mute))
    }

    func test_messageActions_otherUser_whenAuthorIsNotMuted_offersMute() throws {
        // Given
        let author = ChatUser.mock(id: .unique)
        try setCurrentUser(mutedUserIds: [.unique])

        // When
        let actionIds = moderationActionIds(forMessageFrom: author)

        // Then
        XCTAssertTrue(actionIds.contains(MessageActionId.mute))
        XCTAssertFalse(actionIds.contains(MessageActionId.unmute))
    }

    func test_messageActions_otherUser_whenAuthorIsBlocked_offersUnblock() throws {
        // Given
        let author = ChatUser.mock(id: .unique)
        try setCurrentUser(blockedUserIds: [author.id])

        // When
        let actionIds = moderationActionIds(forMessageFrom: author)

        // Then
        XCTAssertTrue(actionIds.contains(MessageActionId.unblock))
        XCTAssertFalse(actionIds.contains(MessageActionId.block))
    }

    func test_messageActions_otherUser_whenAuthorIsNotBlocked_offersBlock() throws {
        // Given
        let author = ChatUser.mock(id: .unique)
        try setCurrentUser(blockedUserIds: [.unique])

        // When
        let actionIds = moderationActionIds(forMessageFrom: author)

        // Then
        XCTAssertTrue(actionIds.contains(MessageActionId.block))
        XCTAssertFalse(actionIds.contains(MessageActionId.unblock))
    }

    func test_messageActions_otherUser_whenAuthorIsMutedAndBlocked_offersUnmuteAndUnblock() throws {
        // Given
        let author = ChatUser.mock(id: .unique)
        try setCurrentUser(mutedUserIds: [author.id], blockedUserIds: [author.id])

        // When
        let actionIds = moderationActionIds(forMessageFrom: author)

        // Then
        XCTAssertEqual(actionIds, [MessageActionId.unmute, MessageActionId.unblock])
    }

    func test_messageActions_otherUser_whenFlagCapability_offersFlagWithConfirmation() throws {
        // Given
        let channel = ChatChannel.mockDMChannel(
            ownCapabilities: [.sendMessage, .markRead, .flagMessage]
        )
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            isSentByCurrentUser: false
        )

        // When
        let messageActions = MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        let flagAction = try XCTUnwrap(messageActions.first { $0.id == MessageActionId.flag })
        XCTAssertEqual(flagAction.title, L10n.Message.Actions.flag)
        XCTAssertEqual(flagAction.confirmationPopup?.title, L10n.Message.Actions.Flag.confirmationTitle)
        XCTAssertEqual(flagAction.confirmationPopup?.buttonTitle, L10n.Message.Actions.flag)
    }

    func test_messageActions_otherUser_withoutFlagCapability_doesNotOfferFlag() {
        // When
        let actionIds = defaultActionIds(forMessageFrom: .mock(id: .unique), channel: mockDMChannel)

        // Then
        XCTAssertFalse(actionIds.contains(MessageActionId.flag))
    }

    func test_messageActions_otherUser_whenMarkReadCapabilityIsMissing_doesNotOfferMarkUnread() {
        // Given
        let channel = ChatChannel.mockDMChannel(ownCapabilities: [.sendMessage, .readEvents])

        // When
        let actionIds = defaultActionIds(forMessageFrom: .mock(id: .unique), channel: channel)

        // Then
        XCTAssertFalse(actionIds.contains(MessageActionId.markUnread))
    }

    func test_messageActions_threadRoot_whenCanMarkRead_offersMarkThreadUnread() {
        // When
        let actionIds = threadRootActionIds(ownCapabilities: [.markRead])

        // Then
        XCTAssertTrue(actionIds.contains(MessageActionId.markUnread))
    }

    func test_messageActions_threadRoot_whenMarkReadCapabilityIsMissing_doesNotOfferMarkThreadUnread() {
        // When
        let actionIds = threadRootActionIds(ownCapabilities: [.readEvents])

        // Then
        XCTAssertFalse(actionIds.contains(MessageActionId.markUnread))
    }

    // MARK: - Message Edit and Delete Windows

    func test_editAction_whenEditWindowExpired_showsSnackBarInsteadOfEditing() throws {
        nonisolated(unsafe) var finishedIdentifier: String?
        let actions = windowExpiredActions(onFinish: { finishedIdentifier = $0.identifier })
        let editAction = try XCTUnwrap(actions.first { $0.id == MessageActionId.edit })
        let snackBar = snackBarExpectation(L10n.Message.Actions.Edit.windowExpired)

        editAction.action()

        wait(for: [snackBar], timeout: defaultTimeout)
        XCTAssertNotNil(finishedIdentifier)
        XCTAssertNotEqual(finishedIdentifier, "edit")
    }

    func test_deleteAction_whenDeleteWindowExpired_showsSnackBarWithoutConfirmation() throws {
        let deleteAction = try XCTUnwrap(windowExpiredActions().first { $0.id == MessageActionId.delete })
        let snackBar = snackBarExpectation(L10n.Message.Actions.Delete.windowExpired)

        deleteAction.action()

        wait(for: [snackBar], timeout: defaultTimeout)
        XCTAssertNil(deleteAction.confirmationPopup)
    }

    // MARK: - Private

    private func windowExpiredActions(
        onFinish: @escaping @MainActor (MessageActionInfo) -> Void = { _ in }
    ) -> [MessageAction] {
        let channel = ChatChannel.mock(
            cid: .unique,
            config: .mock(messageEditWindow: 60, messageDeleteWindow: 60),
            ownCapabilities: [.updateOwnMessage, .deleteOwnMessage]
        )
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: chatClient.currentUserId!),
            createdAt: Date(timeIntervalSinceNow: -120),
            isSentByCurrentUser: true
        )
        return MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: onFinish,
                onError: { _ in }
            )
        )
    }

    private func snackBarExpectation(_ text: String) -> XCTestExpectation {
        expectation(forNotification: .showChannelSnackBarNotification, object: nil) { notification in
            notification.object as? String == text
        }
    }
    
    private var mockDMChannel: ChatChannel {
        ChatChannel.mockDMChannel(
            ownCapabilities: [
                .deleteOwnMessage,
                .updateOwnMessage,
                .sendMessage,
                .uploadFile,
                .pinMessage,
                .markRead
            ]
        )
    }
    
    private func setCurrentUser(mutedUserIds: [UserId] = [], blockedUserIds: [UserId] = []) throws {
        let database = chatClient.databaseContainer
        try database.createCurrentUser(id: chatClient.currentUserId!)
        try mutedUserIds.forEach { try database.createUser(id: $0) }
        try database.writeSynchronously { session in
            let currentUser = try XCTUnwrap(session.currentUser)
            currentUser.blockedUserIds = Set(blockedUserIds)
            currentUser.mutedUsers = Set(mutedUserIds.compactMap { session.user(id: $0) })
        }
    }

    private func moderationActionIds(forMessageFrom author: ChatUser) -> [String] {
        let moderationActionIds = [MessageActionId.mute, MessageActionId.unmute, MessageActionId.block, MessageActionId.unblock]
        return defaultActionIds(forMessageFrom: author, channel: mockDMChannel).filter(moderationActionIds.contains)
    }

    private func defaultActionIds(forMessageFrom author: ChatUser, channel: ChatChannel) -> [String] {
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: author,
            isSentByCurrentUser: false
        )
        return MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )
        .map(\.id)
    }

    private func threadRootActionIds(ownCapabilities: Set<ChannelCapability>) -> [String] {
        let channel = ChatChannel.mockDMChannel(ownCapabilities: ownCapabilities)
        let message = ChatMessage.mock(
            id: .unique,
            cid: channel.cid,
            text: "Test",
            author: .mock(id: .unique),
            replyCount: 1,
            isSentByCurrentUser: false
        )
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: channel.cid,
            messageId: message.id
        )
        messageController.replies_mock = [.mock()]
        let channelControllerFactory = MessageControllerFactory_Mock()
        channelControllerFactory.messageController = messageController
        streamChat?.utils.channelControllerFactory = channelControllerFactory
        return MessageAction.defaultActions(
            for: SupportedMessageActionsOptions(
                message: message,
                channel: channel,
                onFinish: { _ in },
                onError: { _ in }
            )
        )
        .map(\.id)
    }

    private func makeChannelController(messages: [ChatMessage] = []) -> ChatChannelController_Mock {
        let channelController = ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            messages: messages
        )
        channelController.simulateInitial(
            channel: .mockDMChannel(),
            messages: messages,
            state: .initialized
        )
        return channelController
    }
}

private final class MessageControllerFactory_Mock: ChannelControllerFactory {
    var messageController: ChatMessageController?

    override func makeMessageController(for messageId: MessageId, channelId: ChannelId) -> ChatMessageController {
        messageController ?? super.makeMessageController(for: messageId, channelId: channelId)
    }
}
