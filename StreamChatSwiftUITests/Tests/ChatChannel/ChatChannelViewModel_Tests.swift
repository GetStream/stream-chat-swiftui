//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import SwiftUI
import XCTest

@MainActor class ChatChannelViewModel_Tests: StreamChatTestCase {
    func test_chatChannelVM_channelIsUpdated() {
        // Given
        let cid = ChannelId.unique
        let initialChannel = ChatChannel.mock(cid: cid)
        let channelController = makeChannelController()
        channelController.channel_mock = initialChannel
        let viewModel = ChatChannelViewModel(channelController: channelController)
        XCTAssertEqual(initialChannel, viewModel.channel)
        
        // When
        let updatedChannel = ChatChannel.mock(cid: cid)
        channelController.channel_mock = updatedChannel
        channelController.delegate?.channelController(
            channelController,
            didUpdateChannel: .update(updatedChannel)
        )
        
        // Then
        XCTAssertEqual(updatedChannel, viewModel.channel)
    }
    
    func test_chatChannelVM_messagesLoaded() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let messages = viewModel.messages

        // Then
        XCTAssert(messages.count == 1)
        XCTAssert(viewModel.isMessageThread == false)
    }

    func test_chatChannelVM_messageGrouping() {
        // Given
        var messages = [ChatMessage]()
        var offset: Double = 200
        for i in 0..<16 {
            if i % 2 == 0 {
                offset += 200
            }
            let createdAt = Date(timeIntervalSince1970: offset)
            let message = ChatMessage.mock(
                id: .unique,
                cid: .unique,
                text: "Test Message \(i)",
                author: ChatUser.mock(id: chatClient.currentUserId!),
                createdAt: createdAt
            )

            messages.append(message)
        }
        let channelController = makeChannelController(messages: messages)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let messagesGroupingInfo = viewModel.messagesGroupingInfo

        // Then
        XCTAssert(messagesGroupingInfo.count == 2)
        for (_, groupingInfo) in messagesGroupingInfo {
            XCTAssert(groupingInfo.count == 1)
        }
    }

    func test_chatChannelVM_scrollToLastMessage() {
        // Given
        let messageId: String = .unique
        let message = ChatMessage.mock(
            id: messageId,
            cid: .unique,
            text: "Test message",
            author: ChatUser.mock(id: chatClient.currentUserId!)
        )
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        viewModel.scrollToLastMessage()

        // Then
        XCTAssert(viewModel.scrolledId!.contains(messageId))
    }

    func test_chatChannelVM_scrollToLastMessage_whenFirstPageNotLoaded_scrollsWhenFirstPageArrives() {
        // Given
        let midPageMessage = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Mid page",
            author: ChatUser.mock(id: chatClient.currentUserId!)
        )
        let newestMessage = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Newest",
            author: ChatUser.mock(id: chatClient.currentUserId!)
        )
        let channelController = makeChannelController(messages: [midPageMessage])
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.showScrollToLatestButton = true

        // When
        viewModel.scrollToLastMessage()

        // Then
        XCTAssertEqual(channelController.loadFirstPageCallCount, 1)
        XCTAssertNotEqual(viewModel.scrolledId, newestMessage.messageId)

        // When the first page arrives
        channelController.hasLoadedAllNextMessages_mock = true
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: [newestMessage],
            changes: [.insert(newestMessage, index: .init(item: 0, section: 0))]
        )

        // Then
        XCTAssertEqual(viewModel.scrolledId, newestMessage.messageId)
        XCTAssertFalse(viewModel.showScrollToLatestButton)
    }

    func test_chatChannelVM_messageSentTapped_whenEditingMessage_shouldNotScroll() {
        // Given
        let messageId: String = .unique
        let message = ChatMessage.mock(
            id: messageId,
            cid: .unique,
            text: "Test message",
            author: ChatUser.mock(id: chatClient.currentUserId!)
        )
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.editedMessage = .unique

        // When
        viewModel.messageSentTapped()

        // Then
        XCTAssertNil(viewModel.scrolledId)
    }

    func test_chatChannelVM_currentDateString() {
        // Given
        streamChat = StreamChat(
            chatClient: chatClient,
            utils: Utils(
                messageListConfig: .init(dateIndicatorPlacement: .overlay)
            )
        )
        let expectedDate = "Jan 01"
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        viewModel.showScrollToLatestButton = true
        viewModel.handleMessageAppear(index: 0, scrollDirection: .up)

        // Then
        let dateString = viewModel.currentDateString
        XCTAssertEqual(dateString, expectedDate)
    }

    func test_chatChannelVM_showReactionsOverlay() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        viewModel.showReactionOverlay(for: AnyView(EmptyView()))

        // Then
        XCTAssert(viewModel.currentSnapshot != nil)
        XCTAssert(viewModel.reactionsShown == true)
    }

    func test_chatChannelVM_listRefresh() {
        // Given
        var messages = [ChatMessage]()
        for i in 0..<250 {
            let message = ChatMessage.mock(
                id: .unique,
                cid: .unique,
                text: "Test Message \(i)",
                author: ChatUser.mock(id: chatClient.currentUserId!)
            )
            messages.append(message)
        }
        let channelController = makeChannelController(messages: messages)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let initialListId = viewModel.listId
        channelController.simulate(messages: messages, changes: [])

        // Then
        let newListId = viewModel.listId
        XCTAssert(initialListId != newListId)
    }

    func test_chatChannelVM_listNoRefresh() {
        // Given
        var messages = [ChatMessage]()
        for i in 0..<200 {
            let message = ChatMessage.mock(
                id: .unique,
                cid: .unique,
                text: "Test Message \(i)",
                author: ChatUser.mock(id: chatClient.currentUserId!)
            )
            messages.append(message)
        }
        let channelController = makeChannelController(messages: messages)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let initialListId = viewModel.listId
        channelController.simulate(messages: messages, changes: [])

        // Then
        let newListId = viewModel.listId
        XCTAssert(initialListId == newListId)
    }

    func test_chatChannelVM_newMessageSentScrollsToNewestMessage() {
        // Given
        var messages = [ChatMessage]()
        for i in 0..<5 {
            let message = ChatMessage.mock(
                id: .unique,
                cid: .unique,
                text: "Test Message \(i)",
                author: ChatUser.mock(id: chatClient.currentUserId!)
            )
            messages.append(message)
        }
        let channelController = makeChannelController(messages: messages)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        viewModel.showScrollToLatestButton = true
        viewModel.messageSentTapped()
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: messages,
            changes: [
                .insert(messages[0], index: .init(item: 0, section: 0)),
                .update(messages[1], index: .init(item: 1, section: 0))
            ]
        )

        // Then
        XCTAssertEqual(viewModel.scrolledId, messages[0].id)
    }

    func test_chatChannelVM_newMessageSent_whenUpdateIsReportedBeforeInsertion_scrollsToNewestMessage() {
        // Given
        var messages = [ChatMessage]()
        for i in 0..<5 {
            let message = ChatMessage.mock(
                id: .unique,
                cid: .unique,
                text: "Test Message \(i)",
                author: ChatUser.mock(id: chatClient.currentUserId!)
            )
            messages.append(message)
        }
        let channelController = makeChannelController(messages: messages)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        viewModel.showScrollToLatestButton = true
        viewModel.messageSentTapped()
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: messages,
            changes: [
                .update(messages[4], index: .init(item: 4, section: 0)),
                .insert(messages[0], index: .init(item: 0, section: 0))
            ]
        )

        // Then
        XCTAssertEqual(viewModel.scrolledId, messages[0].id)
    }

    func test_chatChannelVM_newMessageSent_whenFirstPageNotLoaded_doesNotScrollToCurrentNewestMessage() {
        // Given
        var messages = [ChatMessage]()
        for i in 0..<5 {
            let message = ChatMessage.mock(
                id: .unique,
                cid: .unique,
                text: "Test Message \(i)",
                author: ChatUser.mock(id: chatClient.currentUserId!)
            )
            messages.append(message)
        }
        let channelController = makeChannelController(messages: messages)
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        viewModel.showScrollToLatestButton = true
        viewModel.messageSentTapped()
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: messages,
            changes: [
                .insert(messages[0], index: .init(item: 0, section: 0))
            ]
        )

        // Then
        XCTAssertNotEqual(viewModel.scrolledId, messages[0].id)
        XCTAssertEqual(channelController.loadFirstPageCallCount, 0)
    }

    func test_chatChannelVM_newMessagePendingEvent_whenFirstPageNotLoaded_whenMessageSentByCurrentUser_whenMessageNotPartOfThread_thenLoadsFirstPage() {
        // Given
        let channelController = makeChannelController()
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let message = ChatMessage.mock(
            parentMessageId: nil,
            isSentByCurrentUser: true
        )

        // When
        sendPendingMessageEvent(to: viewModel, channelController: channelController, message: message)

        // Then
        XCTAssertEqual(channelController.loadFirstPageCallCount, 1)
    }

    func test_chatChannelVM_newMessagePendingEvent_whenFirstPageLoaded_doesNotLoadFirstPage() {
        // Given
        let channelController = makeChannelController()
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let message = ChatMessage.mock(
            parentMessageId: nil,
            isSentByCurrentUser: true
        )

        // When
        sendPendingMessageEvent(to: viewModel, channelController: channelController, message: message)

        // Then
        XCTAssertEqual(channelController.loadFirstPageCallCount, 0)
    }

    func test_chatChannelVM_newMessagePendingEvent_whenMessageSentByOtherUser_doesNotLoadFirstPage() {
        // Given
        let channelController = makeChannelController()
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let message = ChatMessage.mock(
            parentMessageId: nil,
            isSentByCurrentUser: false
        )

        // When
        sendPendingMessageEvent(to: viewModel, channelController: channelController, message: message)

        // Then
        XCTAssertEqual(channelController.loadFirstPageCallCount, 0)
    }

    func test_chatChannelVM_newMessagePendingEvent_whenMessageIsPartOfThread_doesNotLoadFirstPage() {
        // Given
        let channelController = makeChannelController()
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let message = ChatMessage.mock(
            parentMessageId: .unique,
            isSentByCurrentUser: true
        )

        // When
        sendPendingMessageEvent(to: viewModel, channelController: channelController, message: message)

        // Then
        XCTAssertEqual(channelController.loadFirstPageCallCount, 0)
    }

    func test_chatChannelVM_newMessagePendingEvent_whenThread_whenReplyHasDifferentParentId_doesNotLoadFirstPage() {
        // Given
        let channelController = makeChannelController()
        let threadRootId: MessageId = .unique
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: channelController.cid,
            messageId: threadRootId
        )
        messageController.hasLoadedAllNextReplies_mock = false
        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            messageController: messageController
        )
        let message = ChatMessage.mock(
            parentMessageId: .unique,
            isSentByCurrentUser: true
        )

        // When
        sendPendingMessageEvent(to: viewModel, channelController: channelController, message: message)

        // Then
        XCTAssertEqual(messageController.loadFirstPageCallCount, 0)
    }

    func test_chatChannelVM_newMessagePendingEvent_whenDifferentChannel_doesNotLoadFirstPage() {
        // Given
        let channelController = makeChannelController()
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let message = ChatMessage.mock(
            parentMessageId: nil,
            isSentByCurrentUser: true
        )

        // When
        let pendingEvent = NewMessagePendingEvent(message: message, cid: .unique)
        viewModel.eventsController(
            channelController.client.eventsController(),
            didReceiveEvent: pendingEvent
        )

        // Then
        XCTAssertEqual(channelController.loadFirstPageCallCount, 0)
    }

    func test_chatChannelVM_newMessagePendingEvent_whenFirstPageNotLoaded_scrollsToNewestMessage() {
        // Given
        let midPageMessage = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Mid page",
            author: ChatUser.mock(id: chatClient.currentUserId!)
        )
        let newestMessage = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Newest",
            author: ChatUser.mock(id: chatClient.currentUserId!)
        )
        let channelController = makeChannelController(messages: [midPageMessage])
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.showScrollToLatestButton = true

        // When
        sendPendingMessageEvent(
            to: viewModel,
            channelController: channelController,
            message: ChatMessage.mock(parentMessageId: nil, isSentByCurrentUser: true)
        )
        channelController.hasLoadedAllNextMessages_mock = true
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: [newestMessage],
            changes: [.insert(newestMessage, index: .init(item: 0, section: 0))]
        )

        // Then
        XCTAssertEqual(channelController.loadFirstPageCallCount, 1)
        XCTAssertEqual(viewModel.scrolledId, newestMessage.messageId)
        XCTAssertFalse(viewModel.showScrollToLatestButton)
    }

    func test_chatChannelVM_messageThread() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            messageController: messageController
        )

        // When
        let isMessageThread = viewModel.isMessageThread

        // Then
        XCTAssert(isMessageThread == true)
    }

    func test_chatChannelVM_messageActionInlineReplyExecuted() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let messageActionInfo = MessageActionInfo(
            message: viewModel.messages[0],
            identifier: "inlineReply"
        )

        // When
        viewModel.messageActionExecuted(messageActionInfo)

        // Then
        XCTAssert(viewModel.quotedMessage != nil)
        XCTAssert(viewModel.quotedMessage == viewModel.messages[0])
    }

    func test_chatChannelVM_messageActionEditExecuted() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let messageActionInfo = MessageActionInfo(
            message: viewModel.messages[0],
            identifier: "edit"
        )

        // When
        viewModel.messageActionExecuted(messageActionInfo)

        // Then
        XCTAssert(viewModel.editedMessage != nil)
        XCTAssert(viewModel.editedMessage == viewModel.messages[0])
    }

    func test_chatChannelVM_regularMessageHeader() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let headerType = viewModel.channelHeaderType

        // Then
        XCTAssert(headerType == .regular)
        XCTAssert(viewModel.shouldShowInlineTypingIndicator == false)
    }

    func test_chatChannelVM_typingIndicatorMessageHeader() {
        // Given
        let utils = Utils(
            messageListConfig: MessageListConfig(typingIndicatorPlacement: .navigationBar)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )
        let headerType = viewModel.channelHeaderType

        // Then
        XCTAssert(headerType == .typingIndicator)
    }

    func test_chatChannelVM_typingIndicatorInline() {
        // Given
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )

        // Then
        XCTAssert(viewModel.shouldShowInlineTypingIndicator == true)
    }

    // MARK: - Automatic typing indicator placement

    func test_chatChannelVM_automaticPlacement_showsInlineTypingIndicator() {
        // Given
        let utils = Utils(
            messageListConfig: MessageListConfig(typingIndicatorPlacement: .automatic)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )

        // Then
        XCTAssertTrue(viewModel.shouldShowInlineTypingIndicator)
    }

    func test_chatChannelVM_automaticPlacement_hidesNavBarTypingIndicatorWhenAtBottom() {
        // Given
        let utils = Utils(
            messageListConfig: MessageListConfig(typingIndicatorPlacement: .automatic)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.showScrollToLatestButton = false

        // When
        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )

        // Then
        XCTAssertFalse(viewModel.shouldShowNavigationBarTypingIndicator)
        XCTAssertEqual(viewModel.channelHeaderType, .regular)
    }

    func test_chatChannelVM_automaticPlacement_showsNavBarTypingIndicatorWhenScrolledUp() {
        // Given
        let utils = Utils(
            messageListConfig: MessageListConfig(typingIndicatorPlacement: .automatic)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )
        viewModel.showScrollToLatestButton = true

        // Then
        XCTAssertTrue(viewModel.shouldShowNavigationBarTypingIndicator)
        XCTAssertEqual(viewModel.channelHeaderType, .typingIndicator)
    }

    func test_chatChannelVM_automaticPlacement_hidesNavBarTypingIndicatorWhenScrolledBackToBottom() {
        // Given
        let utils = Utils(
            messageListConfig: MessageListConfig(typingIndicatorPlacement: .automatic)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )
        viewModel.showScrollToLatestButton = true
        XCTAssertTrue(viewModel.shouldShowNavigationBarTypingIndicator)

        // When
        viewModel.showScrollToLatestButton = false

        // Then
        XCTAssertFalse(viewModel.shouldShowNavigationBarTypingIndicator)
        XCTAssertEqual(viewModel.channelHeaderType, .regular)
    }

    func test_chatChannelVM_navigationBarPlacement_showsNavBarTypingIndicatorRegardlessOfScroll() {
        // Given
        let utils = Utils(
            messageListConfig: MessageListConfig(typingIndicatorPlacement: .navigationBar)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.showScrollToLatestButton = false

        // When
        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )

        // Then
        XCTAssertTrue(viewModel.shouldShowNavigationBarTypingIndicator)
        XCTAssertFalse(viewModel.shouldShowInlineTypingIndicator)
    }

    func test_chatChannelVM_inlinePlacement_neverShowsNavBarTypingIndicator() {
        // Given
        let utils = Utils(
            messageListConfig: MessageListConfig(typingIndicatorPlacement: .inline)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let channelController = makeChannelController()
        let typingUser: ChatChannelMember = ChatChannelMember.mock(id: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.showScrollToLatestButton = true

        // When
        let channel: ChatChannel = .mockDMChannel(currentlyTypingUsers: Set(arrayLiteral: typingUser))
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: Set(arrayLiteral: typingUser)
        )

        // Then
        XCTAssertFalse(viewModel.shouldShowNavigationBarTypingIndicator)
        XCTAssertTrue(viewModel.shouldShowInlineTypingIndicator)
    }

    func test_chatChannelVM_skipChanges() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let messageId = String.unique
        let message = ChatMessage.mock(
            id: messageId,
            cid: .unique,
            text: "Some text",
            author: .mock(id: .unique)
        )

        // When
        channelController.simulate(
            messages: [message],
            changes: [.update(message, index: .init(row: 0, section: 0))]
        )
        let initial = viewModel.messages
        channelController.simulate(
            messages: [message],
            changes: [.update(message, index: .init(row: 0, section: 0))]
        )
        let after = viewModel.messages

        // Then
        XCTAssert(initial[0].messageId == after[0].messageId)
    }

    func test_chatChannelVM_ephemeral() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let messageId = String.unique
        let message = ChatMessage.mock(
            id: messageId,
            cid: .unique,
            text: "Some text",
            author: .mock(id: .unique)
        )
        let newMessage = ChatMessage.mock(
            id: messageId,
            cid: .unique,
            text: "Some text",
            type: .ephemeral,
            author: .mock(id: .unique)
        )

        // When
        channelController.simulate(
            messages: [message],
            changes: [.update(message, index: .init(row: 0, section: 0))]
        )
        let initial = viewModel.messages
        channelController.simulate(
            messages: [newMessage],
            changes: [.update(newMessage, index: .init(row: 0, section: 0))]
        )
        let after = viewModel.messages

        // Then
        XCTAssert(initial[0].type != after[0].type)
    }

    func test_chatChannelVM_animatedChanges() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Some text",
            author: .mock(id: .unique)
        )
        let newMessage = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "New message",
            author: .mock(id: .unique)
        )

        // When
        channelController.simulate(
            messages: [message],
            changes: [.update(message, index: .init(row: 0, section: 0))]
        )
        let initial = viewModel.messages
        channelController.simulate(
            messages: [message, newMessage],
            changes: [.insert(newMessage, index: .init(row: 1, section: 0))]
        )
        let after = viewModel.messages

        // Then
        XCTAssert(initial.count < after.count)
    }

    func test_chatChannelVM_updateReadIndicators() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let channel = ChatChannel.mockDMChannel()
        let read = ChatChannelRead.mock(
            lastReadAt: Date(),
            lastReadMessageId: nil,
            unreadMessagesCount: 1,
            user: .mock(id: .unique)
        )
        let newChannel = ChatChannel.mockDMChannel(reads: [read])

        // When
        channelController.simulate(
            channel: channel,
            change: .update(channel),
            typingUsers: nil
        )
        let readsString = channel.readsString
        channelController.simulate(
            channel: newChannel,
            change: .update(newChannel),
            typingUsers: nil
        )
        let newChannelReadsString = newChannel.readsString

        // Then
        XCTAssert(viewModel.channel! == newChannel)
        XCTAssert(readsString != newChannelReadsString)
    }

    func test_chatChannelVM_threadMessage() {
        // Given
        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Some text",
            author: .mock(id: .unique)
        )
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        NotificationCenter.default.post(
            name: MessageRepliesConstants.threadMessageNavigationNotification,
            object: nil,
            userInfo: [MessageRepliesConstants.threadMessageParentId: message.messageId]
        )

        // Then
        XCTAssert(viewModel.threadMessage == message)
        XCTAssert(viewModel.threadMessageShown == true)

        // When
        viewModel.threadMessageShown = false

        // Then
        XCTAssert(viewModel.threadMessage == nil)
    }

    func test_initialReply_whenChannelAndParentAreUncached_fetchesBothWithChannelClientBeforeOpening() throws {
        let client = ChatClient.mock(isLocalStorageEnabled: false)
        client.currentUserId_mock = .unique
        let api = client.mockAPIClient
        defer { api.cleanUp() }
        let cid = ChannelId.unique
        let parentId = MessageId.unique
        let reply = ChatMessage.mock(cid: cid, parentMessageId: parentId)
        let controller = client.channelController(for: cid)
        let viewModel = ChatChannelViewModel(channelController: controller, scrollToMessage: reply)
        viewModel.onViewAppear()
        XCTAssertNil(viewModel.channel)
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertEqual(api.request_allRecordedCalls.count, 1)

        let parentRequested = expectation(description: "Requested the parent outside the first page")
        api.request_expectation = parentRequested
        api.test_simulateResponse(.success(ChannelPayload.dummy(channel: .dummy(cid: cid))))
        wait(for: [parentRequested], timeout: defaultTimeout)
        XCTAssertEqual(
            try XCTUnwrap(api.request_endpoint),
            StreamChatTestTools.AnyEndpoint(Endpoint<GetMessageResponse>.getMessage(id: parentId))
        )
        XCTAssertEqual(controller.dataStore.channel(cid: cid)?.cid, cid)
        XCTAssertNil(controller.dataStore.message(id: parentId))
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertNil(streamChat?.utils.messageCachingUtils.jumpToReplyId)

        waitUntil(viewModel.$threadMessageShown, description: "Opened the thread after saving its parent", matching: { $0 }) {
            api.test_simulateResponse(.success(GetMessageResponse.dummy(message: .dummy(messageId: parentId, cid: cid))))
        }
        XCTAssertEqual(controller.dataStore.message(id: parentId)?.id, parentId)
        XCTAssertEqual(viewModel.threadMessage?.id, parentId)
        XCTAssertEqual(streamChat?.utils.messageCachingUtils.jumpToReplyId, reply.messageId)
        XCTAssertEqual(api.request_allRecordedCalls.count, 2)
        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_initialReply_whenParentArrivesWithChannel_doesNotFetchItAgain() {
        let controller = makeChannelController()
        let parent = ChatMessage.mock()
        let reply = ChatMessage.mock(parentMessageId: parent.id)
        let viewModel = ChatChannelViewModel(channelController: controller, scrollToMessage: reply)
        viewModel.onViewAppear()
        XCTAssertFalse(viewModel.threadMessageShown)

        controller.simulate(messages: [parent], changes: [])
        controller.synchronize_completion?(nil)

        XCTAssertTrue(viewModel.threadMessageShown)
        XCTAssertEqual(viewModel.threadMessage?.id, parent.id)
        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
        viewModel.threadMessageShown = false
        viewModel.onViewAppear()
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertEqual(controller.synchronize_callCount, 1)
    }

    func test_initialReply_whenParentFetchFails_showsErrorWithoutOpeningThread() {
        defer { chatClient.mockAPIClient.cleanUp() }
        let controller = makeChannelController()
        let reply = ChatMessage.mock(parentMessageId: .unique)
        let viewModel = ChatChannelViewModel(channelController: controller, scrollToMessage: reply)
        viewModel.onViewAppear()
        controller.synchronize_completion?(nil)
        waitUntil(viewModel.$showAlertBanner, description: "Shown an error for the missing parent", matching: { $0 }) {
            chatClient.mockAPIClient.test_simulateResponse(
                Result<GetMessageResponse, Error>.failure(URLError(.badServerResponse))
            )
        }

        XCTAssertNil(viewModel.threadMessage)
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertNil(streamChat?.utils.messageCachingUtils.jumpToReplyId)
    }

    func test_initialReply_whenChannelFetchFails_canRetryWithoutLosingReply() throws {
        let controller = makeChannelController()
        let channel = try XCTUnwrap(controller.channel)
        controller.channel_mock = nil
        let parent = ChatMessage.mock()
        let reply = ChatMessage.mock(parentMessageId: parent.id)
        let viewModel = ChatChannelViewModel(channelController: controller, scrollToMessage: reply)
        viewModel.onViewAppear()
        controller.synchronize_completion?(URLError(.notConnectedToInternet))
        XCTAssertTrue(viewModel.channelLoadingFailed)
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)

        viewModel.synchronizeChannel()
        XCTAssertFalse(viewModel.channelLoadingFailed)
        controller.synchronize_completion?(nil)
        controller.simulate(messages: [parent], changes: [])
        controller.simulate(channel: channel, change: .create(channel), typingUsers: nil)

        XCTAssertEqual(controller.synchronize_callCount, 2)
        XCTAssertEqual(viewModel.threadMessage?.id, parent.id)
        XCTAssertTrue(viewModel.threadMessageShown)
    }

    func test_initialReply_whenAutomaticChannelSyncIsDisabled_usesCachedParent() {
        streamChat?.utils.shouldSyncChannelControllerOnAppear = { _ in false }
        let parent = ChatMessage.mock()
        let controller = makeChannelController(messages: [parent])
        let reply = ChatMessage.mock(parentMessageId: parent.id)
        let viewModel = ChatChannelViewModel(channelController: controller, scrollToMessage: reply)
        viewModel.onViewAppear()

        XCTAssertEqual(controller.synchronize_callCount, 0)
        XCTAssertTrue(viewModel.threadMessageShown)
        XCTAssertEqual(viewModel.threadMessage?.id, parent.id)
        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_initialMessage_scrollsOnlyOnceWhenMessageListAppears() {
        let message = ChatMessage.mock()
        let controller = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: controller, scrollToMessage: message)
        viewModel.onViewAppear()
        controller.synchronize_completion?(nil)
        XCTAssertNil(viewModel.scrolledId)

        viewModel.onMessageListAppear()
        XCTAssertEqual(viewModel.scrolledId, message.messageId)
        viewModel.scrolledId = nil
        viewModel.onMessageListAppear()
        XCTAssertNil(viewModel.scrolledId)
    }

    func test_initialReply_waitsForFirstPageBeforeJumpingInThread() {
        defer { chatClient.mockAPIClient.cleanUp() }
        let parent = ChatMessage.mock()
        let reply = ChatMessage.mock(parentMessageId: parent.id)
        streamChat?.utils.messageCachingUtils.jumpToReplyId = reply.messageId
        let (controller, viewModel) = makeThreadViewModel(parent: parent)
        viewModel.onViewAppear()
        viewModel.onMessageListAppear()
        XCTAssertNil(viewModel.scrolledId)
        XCTAssertEqual(controller.synchronize_callCount, 0)

        waitUntil(viewModel.$scrolledId, description: "Jumped to the selected reply", matching: { $0 == reply.messageId }) {
            chatClient.mockAPIClient.test_simulateResponse(.success(GetRepliesResponse(messages: [])))
        }
        XCTAssertNil(streamChat?.utils.messageCachingUtils.jumpToReplyId)
    }

    func test_initialReply_whenPassedViaScrollToMessageInThread_jumpsToReply() {
        defer { chatClient.mockAPIClient.cleanUp() }
        let parent = ChatMessage.mock()
        let reply = ChatMessage.mock(parentMessageId: parent.id)
        let (_, viewModel) = makeThreadViewModel(parent: parent, scrollToMessage: reply)
        viewModel.onViewAppear()
        viewModel.onMessageListAppear()
        XCTAssertNil(viewModel.scrolledId)

        waitUntil(
            viewModel.$scrolledId,
            description: "Jumped to the reply passed via scrollToMessage",
            matching: { $0 == reply.messageId }
        ) {
            chatClient.mockAPIClient.test_simulateResponse(.success(GetRepliesResponse(messages: [])))
        }
    }

    func test_selectedMessageThread_whenParentIsUncached_fetchesParentBeforeOpening() {
        let (client, cid, viewModel) = makeSyncedRealChannel()
        defer { client.mockAPIClient.cleanUp() }
        let parentId = MessageId.unique
        let replyId = MessageId.unique

        let parentRequested = expectation(description: "Requested uncached parent")
        client.mockAPIClient.request_expectation = parentRequested
        NotificationCenter.default.post(
            name: MessageRepliesConstants.threadMessageNavigationNotification,
            object: nil,
            userInfo: [
                MessageRepliesConstants.threadMessageParentId: parentId,
                MessageRepliesConstants.threadMessageReplyId: replyId
            ]
        )
        wait(for: [parentRequested], timeout: defaultTimeout)
        XCTAssertFalse(viewModel.threadMessageShown)

        waitUntil(viewModel.$threadMessageShown, description: "Opened thread after parent fetch", matching: { $0 }) {
            client.mockAPIClient.test_simulateResponse(
                .success(GetMessageResponse.dummy(message: .dummy(messageId: parentId, cid: cid)))
            )
        }
        XCTAssertEqual(viewModel.threadMessage?.id, parentId)
        XCTAssertEqual(streamChat?.utils.messageCachingUtils.jumpToReplyId, replyId)
    }

    func test_jumpToMessage_whenCachedReplyParentIsUncached_fetchesParentBeforeOpening() {
        let (client, cid, viewModel) = makeSyncedRealChannel()
        defer { client.mockAPIClient.cleanUp() }
        let parentId = MessageId.unique
        let replyId = MessageId.unique

        let savedReply = expectation(description: "Reply cached without its parent")
        client.databaseContainer.write({ session in
            _ = try session.saveMessage(
                payload: .dummy(messageId: replyId, parentId: parentId, cid: cid),
                syncOwnReactions: false,
                cache: nil
            )
        }, completion: { _ in savedReply.fulfill() })
        wait(for: [savedReply], timeout: defaultTimeout)

        let parentRequested = expectation(description: "Requested uncached parent for jumped reply")
        client.mockAPIClient.request_expectation = parentRequested
        XCTAssertFalse(viewModel.jumpToMessage(messageId: replyId))
        wait(for: [parentRequested], timeout: defaultTimeout)
        XCTAssertFalse(viewModel.threadMessageShown)

        waitUntil(viewModel.$threadMessageShown, description: "Opened thread after parent fetch", matching: { $0 }) {
            client.mockAPIClient.test_simulateResponse(
                .success(GetMessageResponse.dummy(message: .dummy(messageId: parentId, cid: cid)))
            )
        }
        XCTAssertEqual(viewModel.threadMessage?.id, parentId)
        XCTAssertEqual(streamChat?.utils.messageCachingUtils.jumpToReplyId, replyId)
    }

    func test_openThread_whenViewDisappearsBeforeParentFetchCompletes_doesNotOpenThread() {
        let (client, cid, viewModel) = makeSyncedRealChannel()
        defer { client.mockAPIClient.cleanUp() }
        let parentId = MessageId.unique

        let parentRequested = expectation(description: "Requested uncached parent")
        client.mockAPIClient.request_expectation = parentRequested
        NotificationCenter.default.post(
            name: MessageRepliesConstants.threadMessageNavigationNotification,
            object: nil,
            userInfo: [MessageRepliesConstants.threadMessageParentId: parentId]
        )
        wait(for: [parentRequested], timeout: defaultTimeout)

        viewModel.onViewDissappear()
        client.mockAPIClient.test_simulateResponse(
            .success(GetMessageResponse.dummy(message: .dummy(messageId: parentId, cid: cid)))
        )

        let settled = expectation(description: "Parent response processed")
        client.databaseContainer.write({ _ in }, completion: { _ in
            DispatchQueue.main.async { settled.fulfill() }
        })
        wait(for: [settled], timeout: defaultTimeout)

        XCTAssertEqual(client.channelController(for: cid).dataStore.message(id: parentId)?.id, parentId)
        XCTAssertNil(viewModel.threadMessage)
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertFalse(viewModel.showAlertBanner)
    }

    func test_jumpToMessage_whenLoadPageAroundFails_allowsSubsequentJump() {
        let controller = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: controller)
        let targetId = MessageId.unique

        XCTAssertFalse(viewModel.jumpToMessage(messageId: targetId))
        XCTAssertEqual(controller.loadPageAroundMessageIdCallCount, 1)
        controller.loadPageAroundMessageId_completion?(URLError(.notConnectedToInternet))

        XCTAssertFalse(viewModel.jumpToMessage(messageId: targetId))
        XCTAssertEqual(controller.loadPageAroundMessageIdCallCount, 2)
    }
    
    func test_chatChannelVM_jumpToInitialMessage() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        
        // When
        let shouldJump = viewModel.jumpToMessage(messageId: message.messageId)
    
        // Then
        XCTAssert(shouldJump == true)
    }
    
    func test_chatChannelVM_jumpToAvailableMessage() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        
        // When
        let shouldJump = viewModel.jumpToMessage(messageId: message2.messageId)
    
        // Then
        XCTAssert(shouldJump == true)
    }
    
    func test_chatChannelVM_jumpToUnavailableMessage() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let message3 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        
        // When
        let shouldJump = viewModel.jumpToMessage(messageId: message3.messageId)
    
        // Then
        XCTAssert(shouldJump == false)
    }
    
    func test_chatChannelVM_jumpToUnknownMessage() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        let shouldJump = viewModel.jumpToMessage(messageId: .unknownMessageId)

        // Then
        XCTAssert(shouldJump == false)
    }

    func test_chatChannelVM_jumpToMessage_setsHighlightedMessageId() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let testExpectation = XCTestExpectation(description: "Highlight should be set")
        testExpectation.assertForOverFulfill = false

        // When
        let shouldJump = viewModel.jumpToMessage(messageId: message2.messageId)

        // Then
        XCTAssert(shouldJump == true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertEqual(viewModel.highlightedMessageId, message2.messageId)
            testExpectation.fulfill()
        }

        wait(for: [testExpectation], timeout: 1.0)
    }

    func test_chatChannelVM_jumpToMessage_clearsHighlightedMessageId() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let testExpectation = XCTestExpectation(description: "Highlight should be cleared")

        // When
        _ = viewModel.jumpToMessage(messageId: message2.messageId)

        // Then
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            XCTAssertNil(viewModel.highlightedMessageId)
            testExpectation.fulfill()
        }

        wait(for: [testExpectation], timeout: 1.5)
    }

    func test_chatChannelVM_jumpToMessage_setsScrolledId() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let message3 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2, message3])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        _ = viewModel.jumpToMessage(messageId: message2.messageId)

        // Then
        XCTAssertEqual(viewModel.scrolledId, message2.messageId)

        // When jumping again while scrolledId is still set
        XCTAssertTrue(viewModel.jumpToMessage(messageId: message3.messageId))

        // Then
        XCTAssertEqual(viewModel.scrolledId, message3.messageId)
    }

    func test_chatChannelVM_jumpToUnknownMessage_loadsAroundLastReadAndScrollsToFirstUnread() {
        // Given
        let newest = ChatMessage.mock()
        let firstUnread = ChatMessage.mock()
        let lastRead = ChatMessage.mock()
        let controller = makeUnreadChannelController(newest: newest, lastRead: lastRead)
        let viewModel = ChatChannelViewModel(channelController: controller)

        // When
        let shouldJump = viewModel.jumpToMessage(messageId: .unknownMessageId)
        controller.mockFirstUnreadMessageId = firstUnread.id
        let updatedMessages = [newest, firstUnread, lastRead]
        controller.messages_mock = updatedMessages

        // Then
        XCTAssertFalse(shouldJump)
        XCTAssertEqual(controller.loadPageAroundMessageId_messageId, lastRead.id)
        waitUntil(
            viewModel.$scrolledId,
            description: "Scrolls to first unread after loading page",
            matching: { $0 == firstUnread.id }
        ) {
            viewModel.dataSource(
                channelDataSource: ChatChannelDataSource(controller: controller),
                didUpdateMessages: updatedMessages,
                changes: []
            )
            controller.loadPageAroundMessageId_completion?(nil)
        }
        XCTAssertEqual(viewModel.firstUnreadMessageId, firstUnread.id)
    }

    func test_chatChannelVM_jumpToUnknownMessage_whenLoadFails_resetsPendingUnreadScroll() {
        // Given
        let newest = ChatMessage.mock()
        let firstUnread = ChatMessage.mock()
        let lastRead = ChatMessage.mock()
        let controller = makeUnreadChannelController(newest: newest, lastRead: lastRead)
        let viewModel = ChatChannelViewModel(channelController: controller)

        // When
        _ = viewModel.jumpToMessage(messageId: .unknownMessageId)
        controller.loadPageAroundMessageId_completion?(URLError(.notConnectedToInternet))
        controller.mockFirstUnreadMessageId = firstUnread.id
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: controller),
            didUpdateMessages: [newest, firstUnread, lastRead],
            changes: []
        )

        // Then
        XCTAssertEqual(viewModel.scrolledId, newest.messageId)
    }

    func test_chatChannelVM_selectedMessageThread_opensThread() {
        // Given
        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Test message",
            author: .mock(id: .unique)
        )
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        NotificationCenter.default.post(
            name: MessageRepliesConstants.threadMessageNavigationNotification,
            object: nil,
            userInfo: [MessageRepliesConstants.threadMessageParentId: message.messageId]
        )

        // Then
        XCTAssertEqual(viewModel.threadMessage, message)
        XCTAssertTrue(viewModel.threadMessageShown)
    }

    func test_chatChannelVM_selectedMessageThread_withThreadReplyMessage_opensThread() {
        // Given
        let parentMessage = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Parent message",
            author: .mock(id: .unique)
        )
        let replyMessage = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Reply message",
            author: .mock(id: .unique),
            parentMessageId: parentMessage.id
        )
        let channelController = makeChannelController(messages: [parentMessage, replyMessage])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        NotificationCenter.default.post(
            name: MessageRepliesConstants.threadMessageNavigationNotification,
            object: nil,
            userInfo: [
                MessageRepliesConstants.threadMessageParentId: parentMessage.messageId,
                MessageRepliesConstants.threadMessageReplyId: replyMessage.messageId
            ]
        )

        // Then
        XCTAssertEqual(viewModel.threadMessage, parentMessage)
        XCTAssertTrue(viewModel.threadMessageShown)
    }

    func test_chatChannelVM_crashWhenIndexAccess() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let message3 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let newMessages = [message1, message2, message3]
        
        // When
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: newMessages,
            changes: [
                .insert(message3, index: IndexPath(row: 2, section: 0)),
                .update(message3, index: IndexPath(row: 2, section: 0)),
                .update(message3, index: IndexPath(row: 3, section: 0)) // intentionally invalid path
            ]
        )
        
        // Then
        XCTAssertEqual(3, viewModel.messages.count)
    }

    func test_chatChannelVM_handleMessageAppear_whenDisplayedMessagesAreBehindDataSourceMessages_doesNotCrash() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let replacementMessage = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        
        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: [replacementMessage],
            changes: [.remove(message2, index: IndexPath(row: 1, section: 0))]
        )
        
        // When
        viewModel.handleMessageAppear(index: 1, scrollDirection: .down)
        
        // Then
        XCTAssertEqual([replacementMessage], viewModel.messages)
    }
    
    func test_chatChannelVM_keepFirstUnreadIndexSetAfterMarkingTheChannelAsRead() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let message3 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2, message3])
        channelController.channel_mock = .mock(cid: .unique, unreadCount: ChannelUnreadCount(messages: 1, mentions: 0))
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.firstUnreadMessageId = message1.id
        viewModel.throttler = Throttler_Mock(interval: 0)
        
        // When
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        
        // Then
        XCTAssertEqual(1, channelController.markReadCallCount)
        XCTAssertNotNil(viewModel.firstUnreadMessageId)
    }
    
    // MARK: - Unread state

    func test_chatChannelVM_canMarkReadInMessageList_whenCaughtUp_isTrue() {
        // Given
        let channelController = makeChannelController(messages: [ChatMessage.mock()])
        channelController.channel_mock = .mockDMChannel()

        // When
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // Then
        XCTAssertTrue(viewModel.canMarkRead)
        XCTAssertTrue(viewModel.canMarkReadInMessageList)
    }

    func test_chatChannelVM_canMarkReadInMessageList_whenUserMarkedMessageUnread_isFalse() {
        // Given
        let channelController = makeChannelController(messages: [ChatMessage.mock()])
        channelController.channel_mock = .mockDMChannel()
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        viewModel.currentUserMarkedMessageUnread = true

        // Then
        XCTAssertTrue(viewModel.canMarkRead)
        XCTAssertFalse(viewModel.canMarkReadInMessageList)
    }

    // MARK: - currentUserMarkedMessageUnread Tests
    
    func test_chatChannelVM_currentUserMarkedMessageUnread_initialValue() {
        // Given
        let channelController = makeChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController)
        
        // Then
        XCTAssertFalse(viewModel.currentUserMarkedMessageUnread)
    }
    
    func test_chatChannelVM_sendReadEventIfNeeded_whenCurrentUserMarkedMessageUnreadIsTrue() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.channel_mock = .mock(cid: .unique, unreadCount: ChannelUnreadCount(messages: 1, mentions: 0))
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = true
        viewModel.throttler = Throttler_Mock(interval: 0)
        
        // When
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        
        // Then
        XCTAssertEqual(0, channelController.markReadCallCount)
    }
    
    func test_chatChannelVM_sendReadEventIfNeeded_whenCurrentUserMarkedMessageUnreadIsFalse() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.channel_mock = .mock(cid: .unique, unreadCount: ChannelUnreadCount(messages: 1, mentions: 0))
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)
        
        // When
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        
        // Then
        XCTAssertEqual(1, channelController.markReadCallCount)
    }
    
    func test_chatChannelVM_sendReadEventIfNeeded_whenChannelHasNoReads_thenMarkReadIsCalled() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.channel_mock = .mockDMChannel(reads: [])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)
        
        // When
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        
        // Then
        XCTAssertEqual(1, channelController.markReadCallCount)
    }
    
    func test_chatChannelVM_sendReadEventIfNeeded_whenChannelReadHasMoreRecentTimestamp_thenMarkReadIsNotCalled() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.channel_mock = .mockDMChannel(
            reads: [.mock(
                lastReadAt: .distantFuture,
                lastReadMessageId: .unique,
                unreadMessagesCount: 0,
                user: .mock(id: chatClient.currentUserId ?? "")
            )]
        )
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)
        
        // When
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        
        // Then
        XCTAssertEqual(0, channelController.markReadCallCount)
    }

    func test_chatChannelVM_sendReadEventIfNeeded_whenSoftUnreadAndReadTimestampIsMoreRecent_callsMarkRead() {
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.channel_mock = .mock(
            cid: .unique,
            unreadCount: .noUnread,
            isSoftUnread: true,
            reads: [.mock(
                lastReadAt: .distantFuture,
                lastReadMessageId: .unique,
                unreadMessagesCount: 0,
                softUnread: true,
                user: .mock(id: chatClient.currentUserId ?? "")
            )]
        )
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)

        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)

        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_onViewAppear_whenEmptyChannelIsSoftUnread_callsMarkRead() {
        let channelController = makeChannelController(messages: [])
        channelController.messages_mock = []
        channelController.channel_mock = .mock(
            cid: .unique,
            unreadCount: .noUnread,
            isSoftUnread: true
        )
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)

        viewModel.onViewAppear()

        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_onViewAppear_whenEmptyChannelIsNotSoftUnread_doesNotCallMarkRead() {
        let channelController = makeChannelController(messages: [])
        channelController.messages_mock = []
        channelController.channel_mock = .mock(
            cid: .unique,
            unreadCount: .noUnread,
            isSoftUnread: false
        )
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)

        viewModel.onViewAppear()

        XCTAssertEqual(0, channelController.markReadCallCount)
    }

    func test_chatChannelVM_applicationWillEnterForeground_whenEmptyChannelIsSoftUnread_callsMarkRead() {
        let channelController = makeChannelController(messages: [])
        channelController.messages_mock = []
        channelController.channel_mock = .mock(
            cid: .unique,
            unreadCount: .noUnread,
            isSoftUnread: true
        )
        channelController.hasLoadedAllNextMessages_mock = false
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)

        viewModel.onViewAppear()
        XCTAssertEqual(0, channelController.markReadCallCount)

        channelController.hasLoadedAllNextMessages_mock = true
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)

        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_whenMarkedSoftUnreadWhileOpen_doesNotAutoMarkReadOnDisappearScrollOrForeground() {
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let cid: ChannelId = .unique
        channelController.channel_mock = .mock(
            cid: cid,
            unreadCount: .noUnread,
            isSoftUnread: false
        )
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)

        viewModel.onViewAppear()
        XCTAssertEqual(0, channelController.markReadCallCount)

        let softUnreadChannel = ChatChannel.mock(
            cid: cid,
            unreadCount: .noUnread,
            isSoftUnread: true
        )
        channelController.channel_mock = softUnreadChannel
        channelController.delegate?.channelController(
            channelController,
            didUpdateChannel: .update(softUnreadChannel)
        )

        XCTAssertTrue(viewModel.currentUserMarkedMessageUnread)

        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)
        viewModel.onViewDissappear()

        XCTAssertEqual(0, channelController.markReadCallCount)
    }

    func test_chatChannelVM_whenMarkedSoftUnreadThenMarkedReadWhileOpen_reEnablesAutoMarkRead() {
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let cid: ChannelId = .unique
        channelController.channel_mock = .mock(
            cid: cid,
            unreadCount: .noUnread,
            isSoftUnread: false
        )
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)

        viewModel.onViewAppear()

        let softUnreadChannel = ChatChannel.mock(cid: cid, unreadCount: .noUnread, isSoftUnread: true)
        channelController.channel_mock = softUnreadChannel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .update(softUnreadChannel))
        XCTAssertTrue(viewModel.currentUserMarkedMessageUnread)

        let readChannel = ChatChannel.mock(cid: cid, unreadCount: .noUnread, isSoftUnread: false)
        channelController.channel_mock = readChannel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .update(readChannel))
        XCTAssertFalse(viewModel.currentUserMarkedMessageUnread)

        viewModel.onViewDissappear()
        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_whenMessageMarkedUnreadInSplitView_showsUnreadOnOpenChannelUntilRead() {
        let state = InjectedValues[\.utils].openChannelUnreadState
        state.isSplitViewActive = true
        let channelController = makeChannelController(messages: [.mock()])
        let cid = channelController.cid!
        channelController.channel_mock = .mock(cid: cid, unreadCount: .noUnread)
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.onViewAppear()

        // A new message does not count as marked unread.
        updateChannel(.mock(cid: cid, unreadCount: .mock(messages: 1)), in: channelController)
        XCTAssertNil(state.markedUnreadCid)

        viewModel.messageActionExecuted(.init(message: .mock(), identifier: MessageActionId.markUnread))
        XCTAssertEqual(cid, state.markedUnreadCid)

        updateChannel(.mock(cid: cid, unreadCount: .noUnread), in: channelController)
        XCTAssertNil(state.markedUnreadCid)
    }

    func test_chatChannelVM_whenMarkedSoftUnreadInSplitView_showsUnreadOnOpenChannelUntilReopened() {
        let state = InjectedValues[\.utils].openChannelUnreadState
        state.isSplitViewActive = true
        let channelController = makeChannelController(messages: [.mock()])
        let cid = channelController.cid!
        channelController.channel_mock = .mock(cid: cid, unreadCount: .noUnread, isSoftUnread: false)
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.onViewAppear()

        updateChannel(.mock(cid: cid, unreadCount: .noUnread, isSoftUnread: true), in: channelController)
        XCTAssertEqual(cid, state.markedUnreadCid)

        // For example, going back from a thread.
        viewModel.onViewDissappear()
        viewModel.onViewAppear()
        XCTAssertEqual(cid, state.markedUnreadCid)

        let reopenedViewModel = ChatChannelViewModel(channelController: channelController)
        reopenedViewModel.onViewAppear()
        XCTAssertNil(state.markedUnreadCid)
    }

    func test_chatChannelVM_whenMarkedUnreadOutsideSplitView_doesNotShowUnreadOnOpenChannel() {
        let state = InjectedValues[\.utils].openChannelUnreadState
        state.isSplitViewActive = false
        let viewModel = ChatChannelViewModel(channelController: makeChannelController(messages: [.mock()]))
        viewModel.onViewAppear()

        viewModel.messageActionExecuted(.init(message: .mock(), identifier: MessageActionId.markUnread))

        XCTAssertTrue(viewModel.currentUserMarkedMessageUnread)
        XCTAssertNil(state.markedUnreadCid)
    }

    func test_chatChannelVM_whenSoftUnreadComesBackWhileMarkingRead_doesNotCountAsMarkedUnread() {
        let channelController = makeChannelController(messages: [])
        let cid = channelController.cid!
        channelController.channel_mock = .mock(cid: cid, unreadCount: .noUnread, isSoftUnread: true)
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)
        viewModel.onViewAppear()
        viewModel.onViewDissappear()
        viewModel.onViewAppear()
        XCTAssertGreaterThan(channelController.markReadCallCount, 0)

        // The channel query response can have the read state from before the mark read request.
        updateChannel(.mock(cid: cid, unreadCount: .noUnread, isSoftUnread: false), in: channelController)
        updateChannel(.mock(cid: cid, unreadCount: .noUnread, isSoftUnread: true), in: channelController)
        XCTAssertFalse(viewModel.currentUserMarkedMessageUnread)

        channelController.markRead_completion?(nil)
        updateChannel(.mock(cid: cid, unreadCount: .noUnread, isSoftUnread: false), in: channelController)
        updateChannel(.mock(cid: cid, unreadCount: .noUnread, isSoftUnread: true), in: channelController)
        XCTAssertTrue(viewModel.currentUserMarkedMessageUnread)
    }

    func test_chatChannelVM_whenMessageMarkedUnread_cancelsDelayedMarkRead() {
        let channelController = makeChannelController(messages: [.mock()])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler(interval: 0.2, broadcastLatestEvent: true, queue: .main)
        viewModel.onViewAppear()
        viewModel.throttler.execute {}
        let markRead = expectation(description: "Delayed mark read")
        markRead.isInverted = true
        viewModel.throttler.execute { markRead.fulfill() }

        viewModel.messageActionExecuted(.init(message: .mock(), identifier: MessageActionId.markUnread))

        waitForExpectations(timeout: 0.5)
    }

    private func updateChannel(_ channel: ChatChannel, in channelController: ChatChannelController_Mock) {
        channelController.channel_mock = channel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .update(channel))
    }

    func test_chatChannelVM_whenMessageMarkedUnreadThenChannelMarkedRead_reEnablesAutoMarkRead() {
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let cid: ChannelId = .unique
        let unreadChannel = ChatChannel.mock(cid: cid, unreadCount: .mock(messages: 1))
        channelController.channel_mock = .mock(cid: cid, unreadCount: .noUnread)
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)
        viewModel.onViewAppear()

        viewModel.messageActionExecuted(.init(message: message, identifier: MessageActionId.markUnread))
        channelController.channel_mock = unreadChannel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .update(unreadChannel))
        XCTAssertTrue(viewModel.currentUserMarkedMessageUnread)

        let readChannel = ChatChannel.mock(cid: cid, unreadCount: .noUnread)
        channelController.channel_mock = readChannel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .update(readChannel))
        XCTAssertFalse(viewModel.currentUserMarkedMessageUnread)

        channelController.channel_mock = unreadChannel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .update(unreadChannel))
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_whenMessageMarkedUnread_channelUpdateBeforeUnreadCount_keepsAutoMarkReadSuppressed() {
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let readChannel = ChatChannel.mock(cid: .unique, unreadCount: .noUnread)
        channelController.channel_mock = readChannel
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.onViewAppear()

        viewModel.messageActionExecuted(.init(message: message, identifier: MessageActionId.markUnread))
        channelController.delegate?.channelController(channelController, didUpdateChannel: .update(readChannel))

        XCTAssertTrue(viewModel.currentUserMarkedMessageUnread)
    }

    func test_chatChannelVM_whenUncachedSoftUnreadChannelLoadsAfterAppear_doesNotSuppressAutoMarkRead() {
        let channelController = makeChannelController(messages: [])
        channelController.messages_mock = []
        channelController.channel_mock = nil
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.throttler = Throttler_Mock(interval: 0)

        viewModel.onViewAppear()

        let loadedSoftUnread = ChatChannel.mock(
            cid: .unique,
            unreadCount: .noUnread,
            isSoftUnread: true
        )
        channelController.channel_mock = loadedSoftUnread
        channelController.delegate?.channelController(
            channelController,
            didUpdateChannel: .update(loadedSoftUnread)
        )

        XCTAssertFalse(viewModel.currentUserMarkedMessageUnread)
        XCTAssertEqual(1, channelController.markReadCallCount)
    }
    
    func test_chatChannelVM_sendReadEventIfNeeded_whenChannelIsNil() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.channel_mock = nil
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)
        
        // When
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        
        // Then
        XCTAssertEqual(0, channelController.markReadCallCount)
    }

    func test_chatChannelVM_handleMessageAppear_doesNotCrashWhenDeallocated() {
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.hasLoadedAllNextMessages_mock = nil
        channelController.channel_mock = .mock(
            cid: .unique,
            unreadCount: ChannelUnreadCount(messages: 1, mentions: 0)
        )

        for _ in 0..<1000 {
            autoreleasepool {
                let viewModel = ChatChannelViewModel(channelController: channelController)
                viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
                viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
                viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
                viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
                viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
                viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
            }
        }
        
        // Then - Should not crash
        XCTAssert(true)
    }

    // MARK: - Pending markRead Tests

    func test_chatChannelVM_sendReadEventIfNeeded_whenLatestMessageIsLocalOnly_thenMarkReadIsNotCalled() {
        // Given - the latest message is still in flight (e.g., the user's first message
        // in an empty channel).
        let pendingMessage = ChatMessage.mock(localState: .pendingSend)
        let channelController = makeChannelController(messages: [pendingMessage])
        channelController.channel_mock = .mockDMChannel(reads: [])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)

        // When
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)

        // Then - markRead must not be called while the message is still local-only.
        XCTAssertEqual(0, channelController.markReadCallCount)
    }

    func test_chatChannelVM_sendReadEventIfNeeded_whenPendingMessageBecomesSent_thenMarkReadIsCalled() {
        // Given - empty channel that received a local pendingSend message.
        let messageId: MessageId = .unique
        let pendingMessage = ChatMessage.mock(id: messageId, localState: .pendingSend)
        let channelController = makeChannelController(messages: [pendingMessage])
        channelController.channel_mock = .mockDMChannel(reads: [])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        XCTAssertEqual(0, channelController.markReadCallCount)

        // When - the same message transitions to fully sent (localState becomes nil).
        let sentMessage = ChatMessage.mock(id: messageId, localState: nil)
        channelController.messages_mock = [sentMessage]
        let dataSource = ChatChannelDataSource(controller: channelController)
        viewModel.dataSource(
            channelDataSource: dataSource,
            didUpdateMessages: [sentMessage],
            changes: [.update(sentMessage, index: IndexPath(row: 0, section: 0))]
        )

        // Then - markRead fires exactly once for the now-sent latest message.
        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_sendReadEventIfNeeded_whenNonEmptyChannelReceivesPendingMessage_thenMarkReadIsCalledOnlyAfterSent() {
        // Given - non-empty channel already at the bottom.
        let existing = ChatMessage.mock(id: .unique, localState: nil)
        let channelController = makeChannelController(messages: [existing])
        channelController.channel_mock = .mockDMChannel(reads: [])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        viewModel.throttler = Throttler_Mock(interval: 0)
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        let baseline = channelController.markReadCallCount

        // When - user sends a new message; it appears in `.pendingSend` first.
        let newId: MessageId = .unique
        let pendingMessage = ChatMessage.mock(id: newId, localState: .pendingSend)
        channelController.messages_mock = [pendingMessage, existing]
        let dataSource = ChatChannelDataSource(controller: channelController)
        viewModel.dataSource(
            channelDataSource: dataSource,
            didUpdateMessages: [pendingMessage, existing],
            changes: [.insert(pendingMessage, index: IndexPath(row: 0, section: 0))]
        )
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)
        XCTAssertEqual(baseline, channelController.markReadCallCount)

        // When - the new message transitions to sent.
        let sentMessage = ChatMessage.mock(id: newId, localState: nil)
        channelController.messages_mock = [sentMessage, existing]
        viewModel.dataSource(
            channelDataSource: dataSource,
            didUpdateMessages: [sentMessage, existing],
            changes: [.update(sentMessage, index: IndexPath(row: 0, section: 0))]
        )

        // Then - markRead fires exactly once for the now-sent latest message.
        XCTAssertEqual(baseline + 1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_onViewDissappear_whenShouldMarkRead_marksReadImmediately() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let throttler = CancelRecordingThrottler()
        viewModel.throttler = throttler
        viewModel.showScrollToLatestButton = false
        channelController.markReadCallCount = 0

        // When
        viewModel.onViewDissappear()

        // Then
        XCTAssertEqual(1, throttler.cancelCallCount)
        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_onViewDissappear_whenCalledRepeatedly_marksReadOnlyOnce() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let throttler = CancelRecordingThrottler()
        viewModel.throttler = throttler
        viewModel.showScrollToLatestButton = false
        channelController.markReadCallCount = 0

        // When
        viewModel.onViewDissappear()
        viewModel.onViewDissappear()

        // Then
        XCTAssertEqual(1, throttler.cancelCallCount)
        XCTAssertEqual(1, channelController.markReadCallCount)
    }

    func test_chatChannelVM_onViewDissappear_whenLatestMessageIsPendingSend_doesNotMarkRead() {
        // Given - user is at the bottom but their newest message is still sending.
        let existing = ChatMessage.mock(id: .unique, localState: nil)
        let pendingMessage = ChatMessage.mock(localState: .pendingSend)
        let channelController = makeChannelController(messages: [pendingMessage, existing])
        channelController.channel_mock = .mockDMChannel(reads: [])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.currentUserMarkedMessageUnread = false
        let throttler = CancelRecordingThrottler()
        viewModel.throttler = throttler
        viewModel.showScrollToLatestButton = false
        channelController.markReadCallCount = 0
        viewModel.handleMessageAppear(index: 0, scrollDirection: .down)

        // When
        viewModel.onViewDissappear()

        // Then - markRead stays deferred until the pending message is sent.
        XCTAssertEqual(1, throttler.cancelCallCount)
        XCTAssertEqual(0, channelController.markReadCallCount)
    }

    func test_chatChannelVM_onViewDissappear_whenScrolledUp_doesNotMarkRead() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        channelController.hasLoadedAllNextMessages_mock = true
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let throttler = CancelRecordingThrottler()
        viewModel.throttler = throttler
        viewModel.showScrollToLatestButton = true
        channelController.markReadCallCount = 0

        // When
        viewModel.onViewDissappear()

        // Then
        XCTAssertEqual(1, throttler.cancelCallCount)
        XCTAssertEqual(0, channelController.markReadCallCount)
    }

    // MARK: - Jump To Message Request

    func test_jumpToMessageRequest_ofTheNewestMessage_highlightsIt() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let highlighted = expectation(description: "highlighted")
        let cancellable = viewModel.$highlightedMessageId
            .first { $0 == message1.messageId }
            .sink { _ in highlighted.fulfill() }

        // When
        NotificationCenter.default.post(
            name: .jumpToMessageNotification,
            object: JumpToMessageRequest(cid: channelController.cid, parentMessageId: nil, messageId: message1.messageId)
        )

        // Then
        wait(for: [highlighted], timeout: defaultTimeout)
        cancellable.cancel()
    }

    func test_jumpToMessageRequest_ofAnotherMessageList_isIgnored() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        for request in [
            JumpToMessageRequest(cid: .unique, parentMessageId: nil, messageId: message2.messageId),
            JumpToMessageRequest(cid: channelController.cid, parentMessageId: .unique, messageId: message2.messageId)
        ] {
            NotificationCenter.default.post(name: .jumpToMessageNotification, object: request)
        }

        // Then
        XCTAssertNil(viewModel.scrolledId)
    }

    // MARK: - highlightMessage Tests

    func test_highlightMessage_highlightsWhenSkipHighlightMessageIdIsNotSet() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let testExpectation = XCTestExpectation(description: "Message should be highlighted")
        
        // When
        viewModel.highlightMessage(withId: message.messageId)
        
        // Then
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertEqual(viewModel.highlightedMessageId, message.messageId)
            testExpectation.fulfill()
        }
        
        wait(for: [testExpectation], timeout: defaultTimeout)
    }
    
    func test_highlightMessage_highlightsWhenSkipHighlightMessageIdDoesNotMatch() {
        // Given
        let message1 = ChatMessage.mock()
        let message2 = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.skipHighlightMessageId = message1.messageId
        let testExpectation = XCTestExpectation(description: "Message should be highlighted")
        
        // When
        viewModel.highlightMessage(withId: message2.messageId)
        
        // Then
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertEqual(viewModel.highlightedMessageId, message2.messageId)
            XCTAssertEqual(viewModel.skipHighlightMessageId, message1.messageId)
            testExpectation.fulfill()
        }
        
        wait(for: [testExpectation], timeout: defaultTimeout)
    }
    
    func test_highlightMessage_doesNotHighlightWhenSkipHighlightMessageIdMatches() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.skipHighlightMessageId = message.messageId
        let testExpectation = XCTestExpectation(description: "Message should not be highlighted")
        
        // When
        viewModel.highlightMessage(withId: message.messageId)
        
        // Then
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertNil(viewModel.highlightedMessageId)
            testExpectation.fulfill()
        }
        
        wait(for: [testExpectation], timeout: defaultTimeout)
    }
    
    func test_highlightMessage_clearsSkipHighlightMessageIdAfterSkipping() {
        // Given
        let message = ChatMessage.mock()
        let channelController = makeChannelController(messages: [message])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.skipHighlightMessageId = message.messageId
        
        // When
        viewModel.highlightMessage(withId: message.messageId)
        
        // Then
        XCTAssertNil(viewModel.skipHighlightMessageId)
        XCTAssertNil(viewModel.highlightedMessageId)
    }

    func test_deinit_stopsAudioPlayerWhenVoiceRecordingIsDisabled() {
        streamChat?.utils.composerConfig.isVoiceRecordingEnabled = false
        let mockPlayer = MockAudioPlayer()
        let handler = AudioSessionHandler()
        handler.isPlaying = true
        handler.rate = .double
        streamChat?.utils._audioPlayer = mockPlayer
        streamChat?.utils._audioSessionHandler = handler

        autoreleasepool {
            _ = ChatChannelViewModel(channelController: makeChannelController())
        }

        let expectation = XCTestExpectation(description: "Audio player cleaned up")
        DispatchQueue.main.async {
            XCTAssertEqual(mockPlayer.seekWasCalledWithTime, 0)
            XCTAssertEqual(mockPlayer.updateRateWasCalledWithRate, .normal)
            XCTAssertTrue(mockPlayer.stopWasCalled)
            XCTAssertNil(self.streamChat?.utils._audioPlayer)
            XCTAssertFalse(handler.isPlaying)
            XCTAssertEqual(handler.rate, .normal)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: defaultTimeout)
    }

    // MARK: - Message grouping

    func test_groupMessages_whenSameAuthorWithinInterval_onlyNewestMessageShowsAllInfo() {
        // Given
        let viewModel = ChatChannelViewModel(channelController: makeChannelController())
        let oldest = makeGroupingMessage(createdAt: 100)
        let middle = makeGroupingMessage(createdAt: 110)
        let newest = makeGroupingMessage(createdAt: 120)

        // When
        viewModel.messages = [newest, middle, oldest]

        // Then
        XCTAssertTrue(showsAllInfo(newest, in: viewModel))
        XCTAssertFalse(showsAllInfo(middle, in: viewModel))
        XCTAssertFalse(showsAllInfo(oldest, in: viewModel))
    }

    func test_groupMessages_whenFollowedByErrorMessage_previousMessageShowsAllInfo() {
        assertGroupIsBroken(byNewerMessageOfType: .error)
    }

    func test_groupMessages_whenFollowedByEphemeralMessage_previousMessageShowsAllInfo() {
        assertGroupIsBroken(byNewerMessageOfType: .ephemeral)
    }

    func test_groupMessages_whenFollowedBySystemMessage_previousMessageShowsAllInfo() {
        assertGroupIsBroken(byNewerMessageOfType: .system)
    }

    func test_groupMessages_whenNewestMessageIsHardDeleted_previousMessageShowsAllInfoAgain() {
        // Given
        let viewModel = ChatChannelViewModel(channelController: makeChannelController())
        let oldest = makeGroupingMessage(createdAt: 100)
        let middle = makeGroupingMessage(createdAt: 110)
        let newest = makeGroupingMessage(createdAt: 120)
        viewModel.messages = [newest, middle, oldest]
        XCTAssertFalse(showsAllInfo(middle, in: viewModel))

        // When
        viewModel.messages = [middle, oldest]

        // Then
        XCTAssertTrue(showsAllInfo(middle, in: viewModel))
        XCTAssertFalse(showsAllInfo(oldest, in: viewModel))
    }

    func test_groupMessages_whenNewestMessageIsSoftDeleted_onlyDeletedMessageShowsAllInfo() {
        // Given
        let viewModel = ChatChannelViewModel(channelController: makeChannelController())
        let oldest = makeGroupingMessage(createdAt: 100)
        let middle = makeGroupingMessage(createdAt: 110)
        let newest = makeGroupingMessage(createdAt: 120)
        viewModel.messages = [newest, middle, oldest]

        // When
        let deletedNewest = makeGroupingMessage(
            id: newest.id,
            type: .deleted,
            createdAt: 120,
            deletedAt: Date(timeIntervalSince1970: 130)
        )
        viewModel.messages = [deletedNewest, middle, oldest]

        // Then
        XCTAssertTrue(showsAllInfo(deletedNewest, in: viewModel))
        XCTAssertFalse(showsAllInfo(middle, in: viewModel))
        XCTAssertFalse(showsAllInfo(oldest, in: viewModel))
    }

    func test_skipsInitialThreadNavigation_scrollsToShowInChannelReplyWithoutOpeningThread() {
        // Given
        let cid = ChannelId.unique
        let parentId = MessageId.unique
        let newest = ChatMessage.mock(id: .unique, cid: cid, text: "Newest")
        let reply = ChatMessage.mock(id: .unique, cid: cid, text: "Sent in channel", parentMessageId: parentId)
        let controller = makeChannelController(messages: [newest, reply])
        controller.channel_mock = .mock(cid: cid)
        let viewModel = ChatChannelViewModel(
            channelController: controller,
            scrollToMessage: reply,
            skipsInitialThreadNavigation: true
        )

        // When
        viewModel.onViewAppear()
        controller.synchronize_completion?(nil)
        viewModel.onMessageListAppear()

        // Then
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertNil(viewModel.threadMessage)
        XCTAssertEqual(viewModel.scrolledId, reply.messageId)
        waitUntil(
            viewModel.$highlightedMessageId,
            description: "Highlighted show-in-channel reply",
            matching: { $0 == reply.messageId }
        )
    }

    func test_skipsInitialThreadNavigation_whenReplyNotInFirstPage_loadsPageAroundReplyWithoutOpeningThread() {
        // Given
        let cid = ChannelId.unique
        let parentId = MessageId.unique
        let newest = ChatMessage.mock(id: .unique, cid: cid, text: "Newest")
        let reply = ChatMessage.mock(id: .unique, cid: cid, text: "Older sent in channel", parentMessageId: parentId)
        let controller = makeChannelController(messages: [newest])
        controller.channel_mock = .mock(cid: cid)
        let viewModel = ChatChannelViewModel(
            channelController: controller,
            scrollToMessage: reply,
            skipsInitialThreadNavigation: true
        )

        // When
        viewModel.onViewAppear()
        controller.synchronize_completion?(nil)
        viewModel.onMessageListAppear()

        // Then
        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertNil(viewModel.threadMessage)
        XCTAssertEqual(controller.loadPageAroundMessageId_messageId, reply.id)
    }

    func test_openSentInChannel_inStandaloneThread_resolvesMatchingReplyWithChannelOnly() {
        // Given
        let cid = ChannelId.unique
        let parent = ChatMessage.mock(id: .unique, cid: cid, text: "Parent")
        let reply = ChatMessage.mock(id: .unique, cid: cid, text: "Sent in channel", parentMessageId: parent.id)
        let channelController = ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            chatChannel: .mock(cid: cid),
            messages: [parent]
        )
        let messageController = ChatMessageController_Mock(
            client: chatClient,
            cid: cid,
            messageId: parent.id,
            replyPaginationHandler: chatClient.makeMessagesPaginationStateHandler()
        )
        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            messageController: messageController
        )
        viewModel.onViewAppear()
        messageController.simulate(replies: [reply], changes: [])

        let notification = Notification(
            name: MessageRepliesConstants.channelMessageNavigationNotification,
            userInfo: [
                MessageRepliesConstants.channelMessageMessageId: reply.id,
                MessageRepliesConstants.channelMessageCid: cid
            ]
        )

        // When
        viewModel.openSentInChannel(from: notification)

        // Then
        XCTAssertTrue(viewModel.sentInChannelShown)
        XCTAssertEqual(viewModel.sentInChannelSelection?.channel.cid, cid)
        XCTAssertEqual(viewModel.sentInChannelSelection?.message?.id, reply.id)
        XCTAssertEqual(viewModel.sentInChannelSelection?.threadReplyNavigation, ThreadReplyNavigation.channelOnly)

        // Clearing active state drops the stored selection.
        viewModel.sentInChannelShown = false
        XCTAssertNil(viewModel.sentInChannelSelection)
    }

    func test_openSentInChannel_ignoresUnrelatedChannelInactiveThreadAndNonThread() {
        // Given
        let cid = ChannelId.unique
        let otherCid = ChannelId.unique
        let parent = ChatMessage.mock(id: .unique, cid: cid, text: "Parent")
        let reply = ChatMessage.mock(id: .unique, cid: cid, text: "Sent in channel", parentMessageId: parent.id)
        let otherReply = ChatMessage.mock(id: .unique, cid: otherCid, text: "Other channel", parentMessageId: .unique)
        let channelController = ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            chatChannel: .mock(cid: cid),
            messages: [parent, reply]
        )
        let messageController = ChatMessageController_Mock(
            client: chatClient,
            cid: cid,
            messageId: parent.id,
            replyPaginationHandler: chatClient.makeMessagesPaginationStateHandler()
        )

        // Non-thread channel view model ignores openSentInChannel.
        let channelViewModel = ChatChannelViewModel(channelController: channelController)
        channelViewModel.onViewAppear()
        channelViewModel.openSentInChannel(
            from: Notification(
                name: MessageRepliesConstants.channelMessageNavigationNotification,
                userInfo: [
                    MessageRepliesConstants.channelMessageMessageId: reply.id,
                    MessageRepliesConstants.channelMessageCid: cid
                ]
            )
        )
        XCTAssertFalse(channelViewModel.sentInChannelShown)
        XCTAssertNil(channelViewModel.sentInChannelSelection)

        // Thread ignores messages from a different channel.
        let threadViewModel = ChatChannelViewModel(
            channelController: channelController,
            messageController: messageController
        )
        threadViewModel.onViewAppear()
        messageController.simulate(replies: [otherReply, reply], changes: [])
        threadViewModel.openSentInChannel(
            from: Notification(
                name: MessageRepliesConstants.channelMessageNavigationNotification,
                userInfo: [
                    MessageRepliesConstants.channelMessageMessageId: otherReply.id,
                    MessageRepliesConstants.channelMessageCid: otherCid
                ]
            )
        )
        XCTAssertFalse(threadViewModel.sentInChannelShown)
        XCTAssertNil(threadViewModel.sentInChannelSelection)

        // Inactive thread ignores notifications when covered by another view.
        threadViewModel.onViewDissappear()
        threadViewModel.openSentInChannel(
            from: Notification(
                name: MessageRepliesConstants.channelMessageNavigationNotification,
                userInfo: [
                    MessageRepliesConstants.channelMessageMessageId: reply.id,
                    MessageRepliesConstants.channelMessageCid: cid
                ]
            )
        )
        XCTAssertFalse(threadViewModel.sentInChannelShown)
        XCTAssertNil(threadViewModel.sentInChannelSelection)
    }

    func test_selectedMessageInChannel_whenInactive_defersJumpUntilViewAppears() {
        let cid = ChannelId.unique
        let latest = ChatMessage.mock(id: .unique, cid: cid, text: "Latest")
        let target = ChatMessage.mock(id: .unique, cid: cid, text: "Sent in channel", parentMessageId: .unique)
        let channelController = ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            chatChannel: .mock(cid: cid),
            messages: [latest, target]
        )
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.onViewAppear()
        viewModel.threadMessageShown = true
        viewModel.onViewDissappear()

        NotificationCenter.default.post(
            name: MessageRepliesConstants.channelMessageNavigationNotification,
            object: nil,
            userInfo: [
                MessageRepliesConstants.channelMessageMessageId: target.id,
                MessageRepliesConstants.channelMessageCid: cid
            ]
        )

        XCTAssertFalse(viewModel.threadMessageShown)
        XCTAssertNil(viewModel.scrolledId)

        viewModel.onViewAppear()
        let jumped = XCTestExpectation(description: "Deferred channel jump runs after appear")
        DispatchQueue.main.async {
            jumped.fulfill()
        }
        wait(for: [jumped], timeout: 1.0)

        XCTAssertEqual(viewModel.scrolledId, target.id)
    }

    func test_selectedMessageInChannel_ignoresNotificationForOtherChannel() {
        let cid = ChannelId.unique
        let otherCid = ChannelId.unique
        let latest = ChatMessage.mock(id: .unique, cid: cid, text: "Latest")
        let otherMessageId = MessageId.unique
        let channelController = ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            chatChannel: .mock(cid: cid),
            messages: [latest]
        )

        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.onViewAppear()
        viewModel.threadMessageShown = true

        NotificationCenter.default.post(
            name: MessageRepliesConstants.channelMessageNavigationNotification,
            object: nil,
            userInfo: [
                MessageRepliesConstants.channelMessageMessageId: otherMessageId,
                MessageRepliesConstants.channelMessageCid: otherCid
            ]
        )

        XCTAssertTrue(viewModel.threadMessageShown)
        XCTAssertNil(viewModel.scrolledId)
    }

    func test_onMessageListAppear_clearsStaleNewestScrolledId() {
        let cid = ChannelId.unique
        let newest = ChatMessage.mock(id: .unique, cid: cid, text: "Newest")
        let older = ChatMessage.mock(id: .unique, cid: cid, text: "Older")
        let channelController = makeChannelController(messages: [newest, older])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        viewModel.dataSource(
            channelDataSource: ChatChannelDataSource(controller: channelController),
            didUpdateMessages: [newest, older],
            changes: []
        )
        XCTAssertEqual(viewModel.scrolledId, newest.messageId)

        viewModel.onMessageListAppear()

        XCTAssertNil(viewModel.scrolledId)
    }

    func test_scrollToLastMessage_whenScrolledIdAlreadyMatchesNewest_resetsAndReassigns() {
        let cid = ChannelId.unique
        let newest = ChatMessage.mock(id: .unique, cid: cid, text: "Newest")
        let older = ChatMessage.mock(id: .unique, cid: cid, text: "Older")
        let channelController = makeChannelController(messages: [newest, older])
        let viewModel = ChatChannelViewModel(channelController: channelController)
        viewModel.scrolledId = newest.messageId
        viewModel.showScrollToLatestButton = true

        viewModel.scrollToLastMessage()

        XCTAssertNil(viewModel.scrolledId)
        XCTAssertFalse(viewModel.showScrollToLatestButton)

        let reassigned = expectation(description: "scrolledId reassigned on next run-loop turn")
        DispatchQueue.main.async {
            reassigned.fulfill()
        }
        wait(for: [reassigned], timeout: defaultTimeout)

        XCTAssertEqual(viewModel.scrolledId, newest.messageId)
    }

    // MARK: - private

    private func makeChannelController(
        messages: [ChatMessage] = []
    ) -> ChatChannelController_Mock {
        ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            messages: messages
        )
    }

    private func waitUntil<Value>(
        _ publisher: Published<Value>.Publisher,
        description: String,
        matching predicate: @escaping (Value) -> Bool,
        performing action: () -> Void = {}
    ) {
        let matched = expectation(description: description)
        let subscription = publisher.first(where: predicate).sink { _ in matched.fulfill() }
        action()
        wait(for: [matched], timeout: defaultTimeout)
        subscription.cancel()
    }

    private func makeSyncedRealChannel() -> (
        client: ChatClient_Mock,
        cid: ChannelId,
        viewModel: ChatChannelViewModel
    ) {
        let client = ChatClient.mock(isLocalStorageEnabled: false)
        client.currentUserId_mock = .unique
        let cid = ChannelId.unique
        let viewModel = ChatChannelViewModel(channelController: client.channelController(for: cid))
        viewModel.onViewAppear()
        waitUntil(viewModel.$channel, description: "Channel synced", matching: { $0 != nil }) {
            client.mockAPIClient.test_simulateResponse(.success(ChannelPayload.dummy(channel: .dummy(cid: cid))))
        }
        return (client, cid, viewModel)
    }

    private func makeThreadViewModel(
        parent: ChatMessage,
        scrollToMessage: ChatMessage? = nil
    ) -> (channelController: ChatChannelController_Mock, viewModel: ChatChannelViewModel) {
        let controller = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: controller.cid,
            messageId: parent.id
        )
        messageController.message_mock = parent
        let viewModel = ChatChannelViewModel(
            channelController: controller,
            messageController: messageController,
            scrollToMessage: scrollToMessage
        )
        return (controller, viewModel)
    }

    private func makeUnreadChannelController(
        newest: ChatMessage,
        lastRead: ChatMessage
    ) -> UnreadChannelController_Mock {
        let controller = UnreadChannelController_Mock(
            channelQuery: .init(cid: .unique),
            channelListQuery: nil,
            client: chatClient
        )
        controller.messages_mock = [newest]
        controller.channel_mock = .mock(
            cid: .unique,
            unreadCount: ChannelUnreadCount(messages: 30, mentions: 0)
        )
        controller.mockLastReadMessageId = lastRead.id
        return controller
    }

    private func assertGroupIsBroken(
        byNewerMessageOfType type: MessageType,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let viewModel = ChatChannelViewModel(channelController: makeChannelController())
        let oldest = makeGroupingMessage(createdAt: 100)
        let previous = makeGroupingMessage(createdAt: 110)
        let breaking = makeGroupingMessage(type: type, createdAt: 120)

        viewModel.messages = [breaking, previous, oldest]

        XCTAssertTrue(showsAllInfo(previous, in: viewModel), file: file, line: line)
        XCTAssertFalse(showsAllInfo(oldest, in: viewModel), file: file, line: line)
    }

    private func makeGroupingMessage(
        id: MessageId = .unique,
        type: MessageType = .regular,
        createdAt: TimeInterval,
        deletedAt: Date? = nil
    ) -> ChatMessage {
        ChatMessage.mock(
            id: id,
            cid: .unique,
            text: "Message \(createdAt)",
            type: type,
            author: .mock(id: chatClient.currentUserId!),
            createdAt: Date(timeIntervalSince1970: createdAt),
            deletedAt: deletedAt,
            isSentByCurrentUser: true
        )
    }

    private func showsAllInfo(_ message: ChatMessage, in viewModel: ChatChannelViewModel) -> Bool {
        viewModel.messagesGroupingInfo[message.id]?.contains(firstMessageKey) == true
    }

    private func sendPendingMessageEvent(
        to viewModel: ChatChannelViewModel,
        channelController: ChatChannelController_Mock,
        message: ChatMessage
    ) {
        let cid = channelController.cid ?? message.cid ?? .unique
        let pendingEvent = NewMessagePendingEvent(message: message, cid: cid)
        viewModel.eventsController(
            channelController.client.eventsController(),
            didReceiveEvent: pendingEvent
        )
    }

    // MARK: - Deferred Channel Creation

    func test_uncreatedDeferredDMChannel_exposesHeaderMetadataFromPreloadedUser() throws {
        let otherUser = ChatUser.mock(id: "mateo", name: "Mateo", isOnline: true)
        let deferredController = try chatClient.channelController(
            createDirectMessageChannelWith: [otherUser.id],
            extraData: [:],
            createsChannelOnFirstMessage: true
        )
        let viewModel = ChatChannelViewModel(
            channelController: deferredController,
            skipsInitialThreadNavigation: false,
            uncreatedChannelMembers: [otherUser]
        )

        XCTAssertTrue(viewModel.isChannelUncreated)
        XCTAssertEqual(viewModel.uncreatedChannelTitle, "Mateo")
        XCTAssertEqual(viewModel.uncreatedChannelSubtitle, L10n.Message.Title.online)
        XCTAssertTrue(viewModel.uncreatedChannelAvatarInfo.isDirectMessage)
        XCTAssertEqual(viewModel.uncreatedChannelAvatarInfo.indicator, .online)
    }

    func test_uncreatedDeferredGroupChannel_exposesGroupNameAndMemberCount() throws {
        let deferredController = try chatClient.channelController(
            createChannelWithId: ChannelId(type: .messaging, id: "launch-group"),
            name: "Launch Squad",
            members: ["alice", "bob"],
            createsChannelOnFirstMessage: true
        )
        let viewModel = ChatChannelViewModel(channelController: deferredController)

        XCTAssertTrue(viewModel.isChannelUncreated)
        XCTAssertEqual(viewModel.uncreatedChannelTitle, "Launch Squad")
        XCTAssertEqual(viewModel.uncreatedChannelSubtitle, L10n.Message.Title.group(3, 0))
        XCTAssertFalse(viewModel.uncreatedChannelAvatarInfo.isDirectMessage)
    }

    func test_uncreatedDeferredChannel_whenSynchronizeFails_doesNotShowChannelLoadingError() {
        let deferredController = DeferredSyncSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        deferredController.synchronizeError = ClientError.ConnectionError()
        let viewModel = ChatChannelViewModel(channelController: deferredController)

        XCTAssertTrue(viewModel.isChannelUncreated)
        XCTAssertFalse(viewModel.channelLoadingFailed)
    }

    func test_uncreatedDeferredChannel_whenReconnected_resynchronizesChannel() {
        let deferredController = DeferredSyncSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        let viewModel = ChatChannelViewModel(channelController: deferredController)
        let initialSyncCount = deferredController.synchronizeCallCount

        viewModel.eventsController(
            chatClient.eventsController(),
            didReceiveEvent: ConnectionStatusUpdated(
                webSocketConnectionState: .connected(healthCheckInfo: HealthCheckInfo(connectionId: .unique))
            )
        )

        XCTAssertEqual(deferredController.synchronizeCallCount, initialSyncCount + 1)
    }
}

private final class DeferredSyncSpyChannelController: ChatChannelController_Mock, @unchecked Sendable {
    var synchronizeCallCount = 0
    var synchronizeError: Error?

    override func synchronize(_ completion: (@MainActor (Error?) -> Void)? = nil) {
        synchronizeCallCount += 1
        MainActor.assumeIsolated {
            completion?(synchronizeError)
        }
    }
}

private class Throttler_Mock: Throttler {
    override func execute(_ action: @escaping () -> Void) {
        action()
    }
}

private class CancelRecordingThrottler: Throttler {
    var cancelCallCount = 0

    init() {
        super.init(interval: 3, queue: .main)
    }

    override func cancel() {
        cancelCallCount += 1
        super.cancel()
    }
}

private class UnreadChannelController_Mock: ChatChannelController_Mock, @unchecked Sendable {
    var mockLastReadMessageId: MessageId?

    override var firstUnreadMessageId: MessageId? {
        mockFirstUnreadMessageId
    }

    override var lastReadMessageId: MessageId? {
        mockLastReadMessageId ?? super.lastReadMessageId
    }
}
