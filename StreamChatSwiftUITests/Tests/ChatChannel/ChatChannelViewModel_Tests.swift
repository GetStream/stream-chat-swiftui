//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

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
        let channelController = makeChannelController(messages: [message1, message2])
        let viewModel = ChatChannelViewModel(channelController: channelController)

        // When
        _ = viewModel.jumpToMessage(messageId: message2.messageId)

        // Then
        XCTAssertEqual(viewModel.scrolledId, message2.messageId)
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

    // MARK: - private

    // MARK: - Loading the Channel

    func test_loadChannel_whenTheChannelIsStored_isLoaded() {
        let channelController = ChatChannelController_Mock.mock(client: chatClient)
        channelController.channel_mock = .mock(cid: .unique)

        let viewModel = ChatChannelViewModel(channelController: channelController)

        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
        XCTAssertEqual(channelController.synchronize_callCount, 1)
    }

    func test_loadChannel_whenTheChannelLoads_isLoaded() {
        let channelController = ChatChannelController_Mock.mock(client: chatClient)
        let viewModel = ChatChannelViewModel(channelController: channelController)
        XCTAssertEqual(viewModel.channelLoadingState, .loading)

        let channel = ChatChannel.mock(cid: .unique)
        channelController.channel_mock = channel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .create(channel))
        channelController.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
    }

    func test_loadChannel_whenTheChannelFailsToLoad_failsUntilItIsLoadedAgain() {
        let channelController = ChatChannelController_Mock.mock(client: chatClient)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        channelController.synchronize_completion?(TestError())
        XCTAssertEqual(viewModel.channelLoadingState, .failed)

        viewModel.loadChannel()

        XCTAssertEqual(viewModel.channelLoadingState, .loading)
        XCTAssertEqual(channelController.synchronize_callCount, 2)
    }

    func test_loadChannel_whenTheRequestFailsButTheChannelIsStored_staysLoaded() {
        let channelController = ChatChannelController_Mock.mock(client: chatClient)
        channelController.channel_mock = .mock(cid: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController)

        channelController.synchronize_completion?(TestError())

        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
    }

    func test_loadChannel_whenOfflineAndTheChannelIsNotStored_failsWithoutARequest() {
        chatClient.connectionStatus_mock = .disconnected(error: nil)
        let channelController = ChatChannelController_Mock.mock(client: chatClient)

        let viewModel = ChatChannelViewModel(channelController: channelController)

        XCTAssertEqual(viewModel.channelLoadingState, .failed)
        XCTAssertEqual(channelController.synchronize_callCount, 0)
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnOpen_createsTheChannel() {
        let channelController = makeDirectMessageChannelController()

        let viewModel = ChatChannelViewModel(channelController: channelController)

        XCTAssertEqual(viewModel.channelLoadingState, .loading)
        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertFalse(channelController.createsChannelOnFirstMessage)
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnFirstMessage_opensImmediatelyAsUncreated() throws {
        try chatClient.databaseContainer.createUser(id: "luke")
        let channelController = makeDirectMessageChannelController()

        let viewModel = ChatChannelViewModel(channelController: channelController, channelCreation: .onFirstMessage)

        XCTAssertTrue(channelController.createsChannelOnFirstMessage)
        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
        XCTAssertEqual(viewModel.uncreatedChannelMembers.map(\.id), ["luke"])
        XCTAssertEqual(viewModel.uncreatedChannelMemberIds, ["luke"])

        channelController.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnFirstMessageWithPreloadedMembers_usesThemDirectly() {
        let preloadedUser = ChatUser.mock(id: "luke", name: "Luke Skywalker")
        let channelController = makeDirectMessageChannelController()

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onFirstMessage(members: [preloadedUser])
        )

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
        XCTAssertEqual(viewModel.uncreatedChannelMembers, [preloadedUser])
        XCTAssertEqual(viewModel.uncreatedChannelMemberIds, ["luke"])
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnFirstMessage_andExistingChannelLoads_isLoaded() {
        let channelController = makeDirectMessageChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController, channelCreation: .onFirstMessage)

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)

        let channel = ChatChannel.mock(cid: ChannelId(type: .messaging, id: "!members-1"))
        channelController.channel_mock = channel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .create(channel))
        channelController.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnFirstMessage_andLookupFails_staysUncreated() {
        let channelController = makeDirectMessageChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController, channelCreation: .onFirstMessage)

        channelController.synchronize_completion?(TestError())

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnFirstMessageWhileDisconnected_opensImmediatelyAsUncreatedWithoutRequest() {
        chatClient.connectionStatus_mock = .disconnected(error: nil)
        let preloadedUser = ChatUser.mock(id: "luke", name: "Luke Skywalker")
        let channelController = makeDirectMessageChannelController()

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onFirstMessage(members: [preloadedUser])
        )

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
        XCTAssertEqual(viewModel.uncreatedChannelMembers, [preloadedUser])
        XCTAssertEqual(channelController.synchronize_callCount, 0)
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnFirstMessageWhileConnecting_opensImmediatelyAsUncreatedWithoutRequest() {
        chatClient.connectionStatus_mock = .connecting
        let preloadedUser = ChatUser.mock(id: "luke", name: "Luke Skywalker")
        let channelController = makeDirectMessageChannelController()

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onFirstMessage(members: [preloadedUser])
        )

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
        XCTAssertEqual(viewModel.uncreatedChannelMembers, [preloadedUser])
        XCTAssertEqual(channelController.synchronize_callCount, 0)
    }

    func test_loadChannel_ofANewDirectMessage_whenCreatedOnFirstMessageWhileOffline_syncsOnReconnect() {
        chatClient.connectionStatus_mock = .disconnected(error: nil)
        let channelController = makeDirectMessageChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController, channelCreation: .onFirstMessage)

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
        XCTAssertEqual(channelController.synchronize_callCount, 0)

        chatClient.connectionStatus_mock = .connected
        viewModel.eventsController(
            chatClient.eventsController(),
            didReceiveEvent: ConnectionStatusUpdated(
                webSocketConnectionState: .connected(
                    healthCheckInfo: HealthCheckInfo(connectionId: "conn-1")
                )
            )
        )

        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
    }

    func test_subclassOverridingThreeParameterInit_defaultsToOnOpen() {
        final class CustomChannelViewModel: ChatChannelViewModel {
            override init(
                channelController: ChatChannelController,
                messageController: ChatMessageController? = nil,
                scrollToMessage: ChatMessage? = nil
            ) {
                super.init(
                    channelController: channelController,
                    messageController: messageController,
                    scrollToMessage: scrollToMessage
                )
            }
        }

        let channelController = makeDirectMessageChannelController()
        let viewModel = CustomChannelViewModel(channelController: channelController)

        XCTAssertEqual(viewModel.channelCreation, .onOpen)
        XCTAssertFalse(channelController.createsChannelOnFirstMessage)
    }

    func test_loadChannel_whenSyncOnAppearDisabledAndCreatedOnFirstMessageWithUnstoredChannel_loadsChannel() {
        let previousShouldSync = InjectedValues[\.utils].shouldSyncChannelControllerOnAppear
        InjectedValues[\.utils].shouldSyncChannelControllerOnAppear = { _ in false }
        defer { InjectedValues[\.utils].shouldSyncChannelControllerOnAppear = previousShouldSync }

        let channelController = makeDirectMessageChannelController()
        let viewModel = ChatChannelViewModel(channelController: channelController, channelCreation: .onFirstMessage)

        XCTAssertTrue(channelController.createsChannelOnFirstMessage)
        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
    }

    func test_loadChannel_whenSyncOnAppearDisabledAndCreatedOnFirstMessageWithStoredChannel_doesNotSync() {
        let previousShouldSync = InjectedValues[\.utils].shouldSyncChannelControllerOnAppear
        InjectedValues[\.utils].shouldSyncChannelControllerOnAppear = { _ in false }
        defer { InjectedValues[\.utils].shouldSyncChannelControllerOnAppear = previousShouldSync }

        let channelController = ChatChannelController_Mock.mock(client: chatClient)
        channelController.channel_mock = .mock(cid: .unique)
        let viewModel = ChatChannelViewModel(channelController: channelController, channelCreation: .onFirstMessage)

        XCTAssertEqual(channelController.synchronize_callCount, 0)
        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
    }

    func test_loadChannel_whenCreatedOnFirstMessageAndPreloadedMembersIncludeCurrentUser_excludesCurrentUser() {
        let currentUserId = chatClient.currentUserId ?? "leia"
        let currentUser = ChatUser.mock(id: currentUserId, name: "Leia")
        let luke = ChatUser.mock(id: "luke", name: "Luke")
        let channelController = makeDirectMessageChannelController()

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onFirstMessage(members: [currentUser, luke])
        )

        XCTAssertEqual(viewModel.channelLoadingState, .uncreated)
        XCTAssertEqual(viewModel.uncreatedChannelMembers, [luke])
    }

    func test_loadChannel_whenRetriedWhilePreviousRequestInFlight_ignoresStaleFailure() {
        let channelController = ChatChannelController_Mock.mock(client: chatClient)
        let viewModel = ChatChannelViewModel(channelController: channelController)
        let firstCompletion = channelController.synchronize_completion

        viewModel.loadChannel()
        let secondCompletion = channelController.synchronize_completion

        firstCompletion?(TestError())
        XCTAssertEqual(viewModel.channelLoadingState, .loading)

        let channel = ChatChannel.mock(cid: .unique)
        channelController.channel_mock = channel
        channelController.delegate?.channelController(channelController, didUpdateChannel: .create(channel))
        secondCompletion?(nil)
        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
    }

    func test_loadChannel_whenOfflineAndDirectMessageIsStoredLocally_synchronizesToBindStoredChannel() throws {
        let currentUserId = chatClient.currentUserId ?? "leia"
        let dmCid = ChannelId(type: .messaging, id: "!members-leia-luke")
        try chatClient.databaseContainer.createCurrentUser(id: currentUserId)
        try chatClient.databaseContainer.writeSynchronously { session in
            try session.saveChannel(
                payload: .dummy(
                    channel: .dummy(cid: dmCid),
                    members: [
                        .dummy(user: .dummy(userId: currentUserId)),
                        .dummy(user: .dummy(userId: "luke"))
                    ]
                )
            )
        }
        chatClient.connectionStatus_mock = .disconnected(error: nil)
        let channelController = makeDirectMessageChannelController()

        _ = ChatChannelViewModel(channelController: channelController, channelCreation: .onFirstMessage)

        XCTAssertEqual(channelController.synchronize_callCount, 1)
    }

    func test_loadChannel_withInitialChannelWhenNotStoredLocally_opensImmediatelyAsLoadedAndSyncs() {
        let initialChannel = ChatChannel.mock(cid: .unique, name: "General")
        let channelController = ChatChannelController_Mock.mock(client: chatClient)

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onOpen,
            initialChannel: initialChannel
        )

        XCTAssertEqual(viewModel.channel, initialChannel)
        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
        XCTAssertEqual(channelController.synchronize_callCount, 1)
    }

    func test_loadChannel_withInitialChannelWhileDisconnected_opensImmediatelyWithoutRequestAndSyncsOnReconnect() {
        chatClient.connectionStatus_mock = .disconnected(error: nil)
        let initialChannel = ChatChannel.mock(cid: .unique, name: "General")
        let channelController = ChatChannelController_Mock.mock(client: chatClient)

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onOpen,
            initialChannel: initialChannel
        )

        XCTAssertEqual(viewModel.channel, initialChannel)
        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
        XCTAssertEqual(channelController.synchronize_callCount, 0)

        chatClient.connectionStatus_mock = .connected
        viewModel.eventsController(
            chatClient.eventsController(),
            didReceiveEvent: ConnectionStatusUpdated(
                webSocketConnectionState: .connected(
                    healthCheckInfo: HealthCheckInfo(connectionId: "conn-1")
                )
            )
        )

        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
    }

    func test_loadChannel_withInitialChannelWhileConnecting_opensImmediatelyWithoutRequest() {
        chatClient.connectionStatus_mock = .connecting
        let initialChannel = ChatChannel.mock(cid: .unique, name: "General")
        let channelController = ChatChannelController_Mock.mock(client: chatClient)

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onOpen,
            initialChannel: initialChannel
        )

        XCTAssertEqual(viewModel.channel, initialChannel)
        XCTAssertEqual(viewModel.channelLoadingState, .loaded)
        XCTAssertEqual(channelController.synchronize_callCount, 0)
    }

    func test_loadChannel_withInitialChannelWhenSyncFails_staysLoadedAndRetriesOnReconnect() {
        chatClient.connectionStatus_mock = .connected
        let initialChannel = ChatChannel.mock(cid: .unique, name: "General")
        let channelController = ChatChannelController_Mock.mock(client: chatClient)

        let viewModel = ChatChannelViewModel(
            channelController: channelController,
            channelCreation: .onOpen,
            initialChannel: initialChannel
        )
        channelController.synchronize_completion?(TestError())

        XCTAssertEqual(viewModel.channel, initialChannel)
        XCTAssertEqual(viewModel.channelLoadingState, .loaded)

        viewModel.eventsController(
            chatClient.eventsController(),
            didReceiveEvent: ConnectionStatusUpdated(
                webSocketConnectionState: .connected(
                    healthCheckInfo: HealthCheckInfo(connectionId: "conn-2")
                )
            )
        )

        XCTAssertEqual(channelController.synchronize_callCount, 2)
    }

    private func makeDirectMessageChannelController() -> ChatChannelController_Mock {
        let input = ChannelInput(
            name: nil,
            imageURL: nil,
            team: nil,
            members: [chatClient.currentUserId ?? "leia", "luke"],
            invites: [],
            filterTags: [],
            extraData: [:]
        )
        return ChatChannelController_Mock.mock(
            channelQuery: ChannelQuery(type: .messaging, id: nil, channelInput: input),
            channelListQuery: nil,
            client: chatClient
        )
    }

    private func makeChannelController(
        messages: [ChatMessage] = []
    ) -> ChatChannelController_Mock {
        ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            messages: messages
        )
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
