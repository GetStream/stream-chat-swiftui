//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor class ChatChannelListViewModel_Tests: StreamChatTestCase {
    override open func setUp() {
        super.setUp()
        let utils = Utils(
            messageListConfig: MessageListConfig(updateChannelsFromMessageList: true)
        )
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
    }

    func test_channelListVMCreation_channelsLoaded() {
        // Given
        let channelListController = makeChannelListController()

        // When
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )

        // Then
        XCTAssert(viewModel.channels.count == 1)
    }

    func test_channelListVM_channelAdded() {
        // Given
        let channelListController = makeChannelListController()
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )

        // When
        let newChannel1 = ChatChannel.mockDMChannel()
        let newChannel2 = ChatChannel.mockDMChannel()
        channelListController.simulate(
            channels: [newChannel1, newChannel2],
            changes: []
        )

        // Then
        XCTAssert(viewModel.channels.count == 2)
    }

    func test_channelListVM_onChannelAppear_loadNextChannelsCalled() {
        // Given
        let channelListController = makeChannelListController()
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )

        // When
        viewModel.checkForChannels(index: 5)

        // Then
        XCTAssert(channelListController.loadNextChannelsIsCalled == true)
    }

    func test_channelListVM_onChannelAppear_loadNextChannelsNotCalled() {
        // Given
        var channels = [ChatChannel]()
        for _ in 0..<20 {
            channels.append(ChatChannel.mockDMChannel())
        }
        let channelListController = makeChannelListController(channels: channels)
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )

        // When
        viewModel.checkForChannels(index: 0)

        // Then
        XCTAssert(channelListController.loadNextChannelsIsCalled == false)
    }

    func test_channelListVM_onDeleteTapped() {
        // Given
        let viewModel = makeDefaultChannelListVM()
        let channel = ChatChannel.mockDMChannel()

        // When
        viewModel.onDeleteTapped(channel: channel)

        // Then
        XCTAssert(viewModel.channelAlertType == .deleteChannel(channel))
        XCTAssert(viewModel.alertShown == true)
    }

    func test_channelListVM_showErrorPopup() {
        // Given
        let viewModel = makeDefaultChannelListVM()
        let error = NSError(domain: "test", code: 1, userInfo: nil)

        // When
        viewModel.showErrorPopup(error)

        // Then
        XCTAssert(viewModel.channelAlertType == .error)
        XCTAssert(viewModel.alertShown == true)
    }
    
    func test_channelListVM_setChannelAlertType() {
        // Given
        let viewModel = makeDefaultChannelListVM()
        
        // When
        viewModel.setChannelAlertType(.error)
        
        // Then
        XCTAssert(viewModel.channelAlertType == .error)
        XCTAssert(viewModel.alertShown == true)
    }
    
    func test_channelListVM_nameForChannel() {
        // Given
        let expectedName = "test"
        let channel = ChatChannel.mockDMChannel(name: expectedName)
        let viewModel = makeDefaultChannelListVM(channels: [channel])

        // When
        let name = viewModel.name(forChannel: channel)

        // Then
        XCTAssert(name == expectedName)
    }

    func test_channelListVM_onMuteTapped() {
        // Given
        let viewModel = makeDefaultChannelListVM()
        let channel = ChatChannel.mockDMChannel()

        // When
        viewModel.onMuteTapped(channel: channel)

        // Then
        XCTAssert(viewModel.channelAlertType == .muteChannel(channel))
        XCTAssert(viewModel.alertShown == true)
    }

    func test_channelListVM_mute_resetsSwipedChannelId() {
        // Given
        let channel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.swipedChannelId = channel.id

        // When
        viewModel.mute(channel: channel)

        // Then
        XCTAssertNil(viewModel.swipedChannelId)
    }

    func test_channelListVM_muteChannel_onError_showsErrorAlert() {
        // Given
        let channel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        let error = NSError(domain: "test", code: 1, userInfo: nil)

        // When
        viewModel.mute(channel: channel)
        chatClient.mockAPIClient.test_simulateResponse(
            Result<MutedChannelPayloadResponse, Error>.failure(error)
        )

        // Then
        XCTAssert(viewModel.channelAlertType == .error)
        XCTAssert(viewModel.alertShown == true)
    }

    func test_channelListVM_onMoreTapped() {
        // Given
        let channel = ChatChannel.mockDMChannel()
        let viewModel = makeDefaultChannelListVM(channels: [channel])

        // When
        viewModel.onMoreTapped(channel: channel)

        // Then
        XCTAssert(viewModel.channelPopupType == .moreActions(channel))
        XCTAssert(viewModel.channelPopupShown == true)
    }

    func test_channelListVM_deleteChannel() {
        // Given
        let channel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )

        // When
        viewModel.delete(channel: channel)
        channelListController.simulate(
            channels: [],
            changes: [
                ListChange.remove(
                    channel, index: .init(row: 0, section: 0)
                )
            ]
        )

        // Then
        XCTAssert(viewModel.channels.isEmpty)
    }

    func test_channelListVM_queuedChangesUpdate() {
        // Given
        let channelId = ChannelId.unique
        var channel = ChatChannel.mock(cid: channelId)
        let channelListController = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.selectedChannel = ChannelSelectionInfo(channel: channel, message: nil)
        channelListController.simulateInitial(channels: [channel], state: .remoteDataFetched)

        // When
        let message = ChatMessage.mock(
            id: .unique,
            cid: channelId,
            text: "Test message",
            author: .mock(id: .unique, name: "Martin")
        )
        channel = ChatChannel.mock(cid: channelId, unreadCount: .mock(messages: 1), latestMessages: [message])
        channelListController.simulate(
            channels: [channel],
            changes: [.update(channel, index: .init(row: 0, section: 0))]
        )
        viewModel.checkForChannels(index: 0)

        // Then
        XCTAssertEqual(viewModel.channels.count, 1)
        XCTAssertEqual(viewModel.channels.first?.latestMessages.first?.text, "Test message")
    }

    func test_channelListVM_channelDismiss() {
        // Given
        let channelId = ChannelId.unique
        let channel = ChatChannel.mock(cid: channelId, unreadCount: .mock(messages: 1))
        let channelListController = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.selectedChannel = ChannelSelectionInfo(channel: channel, message: nil)

        // When
        notifyChannelDismiss()

        // Then
        XCTAssert(viewModel.selectedChannel == nil)
    }

    func test_channelListVM_hideTabBar() {
        // Given
        let viewModel = makeDefaultChannelListVM()

        // When
        notifyHideTabBar()

        // Then
        XCTAssert(viewModel.hideTabBar == true)
    }
    
    func test_channelListVM_deeplinkToExistingChannel() throws {
        // Given
        let channels = (0..<3).map { ChatChannel.mock(cid: ChannelId(type: .messaging, id: "\($0)")) }
        let channelListController = makeChannelListController(channels: channels)
        let selectedId = channels[1].cid
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: selectedId.rawValue
        )
        
        // Then
        let expectation = XCTestExpectation(description: "SelectedChannel")
        let cancellable = viewModel.$selectedChannel
            .filter { $0?.channel.cid == selectedId }
            .sink { _ in
                expectation.fulfill()
            }
        // Resume synchronize()
        chatClient.mockAPIClient.test_simulateResponse(.success(ChannelListPayload(channels: [])))
        wait(for: [expectation], timeout: defaultTimeout)
        cancellable.cancel()
    }
    
    func test_channelListVM_deeplinkToIncomingChannel() {
        // Given
        let channels = (0..<3).map { ChatChannel.mock(cid: ChannelId(type: .messaging, id: "\($0)")) }
        let channelListController = makeChannelListController(channels: channels)
        let selectedId = ChannelId(type: .messaging, id: "3")
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: selectedId.rawValue
        )
        
        // When
        let expectation = XCTestExpectation(description: "SelectedChannel")
        let cancellable = viewModel.$selectedChannel
            .filter { $0?.channel.cid == selectedId }
            .sink { _ in
                expectation.fulfill()
            }
        let insertedChannel = ChatChannel.mock(cid: selectedId)
        channelListController.simulate(
            channels: channels + [insertedChannel],
            changes: [.insert(insertedChannel, index: IndexPath(item: 0, section: 0))]
        )
        // Resume synchronize()
        chatClient.mockAPIClient.test_simulateResponse(.success(ChannelListPayload(channels: [])))
        
        // Then
        wait(for: [expectation], timeout: defaultTimeout)
        cancellable.cancel()
    }

    // MARK: - Search

    func test_loadAdditionalSearchResults_whenSearchTypeIsChannels_shouldLoadNextChannels() {
        let channelSearchController = ChatChannelSearchController_Mock.mock(client: chatClient)
        let viewModel = makeDefaultChannelListVM(searchType: .channels)
        viewModel.channelSearchController = channelSearchController

        viewModel.loadAdditionalSearchResults(index: 1)

        XCTAssertEqual(channelSearchController.loadNextChannelsCallCount, 1)
    }

    func test_loadAdditionalSearchResults_whenSearchTypeIsMessages_shouldLoadNextMessages() {
        let messageSearchController = ChatMessageSearchController_Mock.mock(client: .mock(isLocalStorageEnabled: false))
        let viewModel = makeDefaultChannelListVM(searchType: .messages)
        viewModel.messageSearchController = messageSearchController

        viewModel.loadAdditionalSearchResults(index: 1)

        XCTAssertEqual(messageSearchController.loadNextMessagesCallCount, 1)
    }

    func test_searchText_whenChanged_whenSearchTypeIsChannels_shouldPerformChannelSearch() {
        let viewModel = makeDefaultChannelListVM(searchType: .channels)

        viewModel.searchText = "Hey"

        XCTAssertNotNil(viewModel.channelSearchController)
        XCTAssertNil(viewModel.messageSearchController)
    }

    func test_searchText_whenChanged_whenSearchTypeIsMessages_shouldPerformMessageSearch() {
        let viewModel = makeDefaultChannelListVM(searchType: .messages)
        viewModel.searchText = "Hey"
        XCTAssertNil(viewModel.channelSearchController)
        XCTAssertNotNil(viewModel.messageSearchController)
    }

    // MARK: - Open Channel

    func test_openChannel_whenChannelExistsInList_shouldScrollToAndOpenChannel() {
        // Given
        let channel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        
        // When
        viewModel.openChannel(with: channel.cid)
        
        // Then
        XCTAssertEqual(viewModel.scrolledChannelId, channel.id)
        
        // Wait for the async delay and verify selectedChannel is set
        let expectation = XCTestExpectation(description: "Channel opened")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            XCTAssertEqual(viewModel.selectedChannel?.channel.id, channel.id)
            XCTAssertNil(viewModel.scrolledChannelId)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    func test_openChannel_whenChannelNotInList_shouldLoadNextChannelsUntilFound() {
        // Given
        let existingChannel = ChatChannel.mockDMChannel()
        let targetChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        
        // When
        viewModel.openChannel(with: targetChannel.cid)
        
        // Then
        XCTAssertEqual(channelListController.loadNextChannelsCallCount, 1)
        
        // Simulate the channel being found after loading
        channelListController.simulate(
            channels: [existingChannel, targetChannel],
            changes: [.insert(targetChannel, index: .init(row: 1, section: 0))]
        )
        
        // When
        viewModel.openChannel(with: targetChannel.cid)
        
        // Verify the channel is eventually opened
        let expectation = XCTestExpectation(description: "Channel opened after loading")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertEqual(viewModel.selectedChannel?.channel.id, targetChannel.id)
            XCTAssertNil(viewModel.scrolledChannelId)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    func test_openChannel_whenChannelNotFoundAndNoMoreChannels_shouldSetScrolledChannelIdToNil() {
        // Given
        let existingChannel = ChatChannel.mockDMChannel()
        let targetChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        
        // When
        viewModel.openChannel(with: targetChannel.cid)
        
        // Then
        XCTAssertNil(viewModel.scrolledChannelId)
        XCTAssertNil(viewModel.selectedChannel)
    }
    
    func test_openChannel_whenChannelFoundAfterMultipleLoads_shouldEventuallyOpenChannel() {
        // Given
        let existingChannel = ChatChannel.mockDMChannel()
        let targetChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        
        // When
        viewModel.openChannel(with: targetChannel.cid)
        
        // Then
        XCTAssertEqual(channelListController.loadNextChannelsCallCount, 1)
        
        // Simulate first load not finding the channel
        channelListController.simulate(
            channels: [existingChannel],
            changes: []
        )
        
        // Simulate second load finding the channel
        channelListController.simulate(
            channels: [existingChannel, targetChannel],
            changes: [.insert(targetChannel, index: .init(row: 1, section: 0))]
        )
        
        viewModel.openChannel(with: targetChannel.cid)
        
        // Verify the channel is eventually opened
        let expectation = XCTestExpectation(description: "Channel opened after multiple loads")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertEqual(viewModel.selectedChannel?.channel.id, targetChannel.id)
            XCTAssertNil(viewModel.scrolledChannelId)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    func test_openChannel_whenSearching_shouldClearSearchState() {
        // Given
        let existingChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil,
            searchType: .messages
        )
        viewModel.searchText = "query"
        XCTAssertTrue(viewModel.isSearching, "Precondition failed: isSearching should be true before opening a channel")
        
        // When
        viewModel.openChannel(with: existingChannel.cid)
        
        // Then
        XCTAssertFalse(viewModel.isSearching, "isSearching should be false after opening a channel")
        XCTAssertEqual(viewModel.searchText, "", "searchText should be cleared after opening a channel")
        XCTAssertNil(viewModel.messageSearchController, "Message search controller should be cleared when search ends")
        XCTAssertNil(viewModel.channelSearchController, "Channel search controller should be cleared when search ends")
    }
    
    func test_openChannel_whenUnifiedSearchIsPresented_shouldDismissIt() {
        // Given
        let existingChannel = ChatChannel.mockDMChannel()
        let viewModel = ChatChannelListViewModel(
            channelListController: makeChannelListController(channels: [existingChannel]),
            selectedChannelId: nil,
            searchType: .unified
        )
        viewModel.isUnifiedSearchPresented = true

        // When
        viewModel.openChannel(with: existingChannel.cid)

        // Then
        XCTAssertFalse(viewModel.isUnifiedSearchPresented)
    }

    func test_openChannel_whenSelectedChannelIsSet_shouldClearSelectedChannel() {
        // Given
        let existingChannel = ChatChannel.mockDMChannel()
        let targetChannel = ChatChannel.mockDMChannel() // not in the list
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.selectedChannel = existingChannel.channelSelectionInfo
        XCTAssertNotNil(viewModel.selectedChannel, "Precondition failed: selectedChannel should be set before opening a channel")
        
        // When
        viewModel.openChannel(with: targetChannel.cid)
        
        // Then
        XCTAssertNil(viewModel.selectedChannel, "selectedChannel should be cleared immediately when opening another channel")
    }
    
    // MARK: - Optimized Channel List Updates

    func test_preselectChannel_whenAdaptiveSplitViewActive() {
        let channel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )

        viewModel.setSplitViewActive(false)
        viewModel.preselectChannelIfNeeded()
        XCTAssertNil(viewModel.selectedChannel)

        viewModel.setSplitViewActive(true)
        viewModel.preselectChannelIfNeeded()
        XCTAssertEqual(viewModel.selectedChannel?.channel.cid, channel.cid)

        viewModel.selectedChannel = nil
        viewModel.preselectChannelIfNeeded()
        XCTAssertNil(viewModel.selectedChannel)
    }

    func test_channelListUpdates_whenAdaptiveSplitViewActive_thenUpdatesAreNotSkipped() {
        let config = MessageListConfig(updateChannelsFromMessageList: false)
        streamChat = StreamChat(chatClient: chatClient, utils: Utils(messageListConfig: config))
        let existingChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.setSplitViewActive(true)
        viewModel.selectedChannel = existingChannel.channelSelectionInfo

        let insertedChannel = ChatChannel.mockDMChannel()
        channelListController.simulate(
            channels: [insertedChannel, existingChannel],
            changes: [.insert(insertedChannel, index: IndexPath(item: 0, section: 0))]
        )

        XCTAssertEqual(viewModel.channels.count, 2)
    }

    func test_channelListUpdates_whenSplitViewBecomesActive_thenSkippedUpdatesAreApplied() {
        let config = MessageListConfig(updateChannelsFromMessageList: false)
        streamChat = StreamChat(chatClient: chatClient, utils: Utils(messageListConfig: config))
        let existingChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.setSplitViewActive(false)
        viewModel.selectedChannel = existingChannel.channelSelectionInfo

        let insertedChannel = ChatChannel.mockDMChannel()
        channelListController.simulate(
            channels: [insertedChannel, existingChannel],
            changes: [.insert(insertedChannel, index: IndexPath(item: 0, section: 0))]
        )
        XCTAssertEqual(viewModel.channels.count, 1)

        viewModel.setSplitViewActive(true)

        XCTAssertEqual(viewModel.channels.count, 2)
    }

    func test_channelDismissed_whenSplitViewActive_thenSelectsAnotherChannel() {
        let deletedChannel = ChatChannel.mockDMChannel()
        let otherChannel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [deletedChannel, otherChannel])
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        viewModel.setSplitViewActive(true)
        viewModel.selectedChannel = deletedChannel.channelSelectionInfo

        notifyChannelDismiss()

        XCTAssertEqual(viewModel.selectedChannel?.channel.cid, otherChannel.cid)
    }

    func test_selectingAChannel_whenAUnifiedSearchUserIsShown_thenClearsTheUser() {
        let channel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        viewModel.setSplitViewActive(true)
        viewModel.unifiedSearchDestination = .user(
            UnifiedSearchUserDestinationOptions(user: .mock(id: .unique), channelController: nil, isInSplitView: true)
        )

        viewModel.selectedChannel = channel.channelSelectionInfo

        XCTAssertNil(viewModel.unifiedSearchDestination)
    }

    func test_clearingTheSelectedChannel_keepsTheUnifiedSearchUser() {
        let channel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        viewModel.setSplitViewActive(true)
        viewModel.selectedChannel = channel.channelSelectionInfo
        viewModel.selectedChannel = nil
        viewModel.unifiedSearchDestination = .user(
            UnifiedSearchUserDestinationOptions(user: .mock(id: "leia"), channelController: nil, isInSplitView: true)
        )

        viewModel.selectedChannel = nil

        XCTAssertEqual(viewModel.unifiedSearchDestination?.id, "user-leia")
    }

    func test_clearingTheSelectedChannel_clearsTheUnifiedSearchChannel() {
        let channel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [channel])
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        viewModel.setSplitViewActive(true)
        viewModel.selectedChannel = channel.channelSelectionInfo
        viewModel.unifiedSearchDestination = UnifiedSearchDestination(channel.channelSelectionInfo, isInSplitView: true)

        viewModel.selectedChannel = nil

        XCTAssertNil(viewModel.unifiedSearchDestination)
    }

    func test_selectingAnotherChannel_whenAUnifiedSearchMessageIsShown_thenClearsTheMessage() {
        let channel = ChatChannel.mockDMChannel()
        let otherChannel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [channel, otherChannel])
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        viewModel.setSplitViewActive(true)
        let selectionInfo = ChannelSelectionInfo(channel: channel, message: .mock(), searchType: .messages)
        viewModel.selectedChannel = selectionInfo
        viewModel.unifiedSearchDestination = UnifiedSearchDestination(selectionInfo, isInSplitView: true)

        viewModel.selectedChannel = otherChannel.channelSelectionInfo

        XCTAssertNil(viewModel.unifiedSearchDestination)
    }

    func test_channelDismissed_whenStackedNavigation_thenClearsSelection() {
        let channel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [channel, .mockDMChannel()])
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        viewModel.setSplitViewActive(false)
        viewModel.selectedChannel = channel.channelSelectionInfo

        notifyChannelDismiss()

        XCTAssertNil(viewModel.selectedChannel)
    }

    func test_preselectChannel_whenReexpandingFromChannelList() {
        let firstChannel = ChatChannel.mockDMChannel()
        let secondChannel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [firstChannel, secondChannel])
        let viewModel = ChatChannelListViewModel(channelListController: controller)

        viewModel.setSplitViewActive(true)
        viewModel.selectedChannel = secondChannel.channelSelectionInfo
        viewModel.setSplitViewActive(false)
        viewModel.selectedChannel = nil
        viewModel.preselectChannelIfNeeded()
        XCTAssertNil(viewModel.selectedChannel)

        viewModel.setSplitViewActive(true)
        viewModel.preselectChannelIfNeeded()
        XCTAssertEqual(viewModel.selectedChannel?.channel.cid, firstChannel.cid)
    }

    func test_preselectChannel_whenExpandingWithExistingSelection() {
        let firstChannel = ChatChannel.mockDMChannel()
        let secondChannel = ChatChannel.mockDMChannel()
        let controller = makeChannelListController(channels: [firstChannel, secondChannel])
        let viewModel = ChatChannelListViewModel(channelListController: controller)

        viewModel.setSplitViewActive(false)
        viewModel.selectedChannel = secondChannel.channelSelectionInfo
        viewModel.setSplitViewActive(true)
        viewModel.preselectChannelIfNeeded()

        XCTAssertEqual(viewModel.selectedChannel?.channel.cid, secondChannel.cid)
    }

    func test_channelListOptimizedUpdates_whenStackedViewAndSelection_thenUpdatesSkipped() {
        // Given
        let config = MessageListConfig(updateChannelsFromMessageList: false, iPadSplitViewEnabled: false)
        streamChat = StreamChat(chatClient: chatClient, utils: Utils(messageListConfig: config))
        let existingChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])

        // When
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.selectedChannel = .init(channel: existingChannel, message: nil)
        let insertedChannel = ChatChannel.mockDMChannel()
        channelListController.simulate(
            channels: [insertedChannel, existingChannel],
            changes: [.insert(insertedChannel, index: IndexPath(item: 0, section: 0))]
        )

        // Then
        XCTAssertEqual(viewModel.channels.count, 1)
        
        // When selection is popped, changes are applied after the pop started
        viewModel.selectedChannel = nil
        XCTAssertEqual(viewModel.channels.count, 1)
        waitForMainQueueTurn()
        
        XCTAssertEqual(viewModel.channels.count, 2)
    }

    func test_channelListOptimizedUpdates_whenChannelRemovedAndDismissed_thenRemovalIsAppliedAfterDismissalStarted() {
        // Given
        let config = MessageListConfig(updateChannelsFromMessageList: false, iPadSplitViewEnabled: false)
        streamChat = StreamChat(chatClient: chatClient, utils: Utils(messageListConfig: config))
        let leftChannel = ChatChannel.mockDMChannel()
        let otherChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [leftChannel, otherChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.selectedChannel = leftChannel.channelSelectionInfo
        channelListController.simulate(
            channels: [otherChannel],
            changes: [.remove(leftChannel, index: IndexPath(item: 0, section: 0))]
        )
        XCTAssertEqual(viewModel.channels.count, 2, "Precondition failed: the removal should be skipped while the channel is open")

        // When
        notifyChannelDismiss()

        // Then
        XCTAssertNil(viewModel.selectedChannel)
        XCTAssertEqual(viewModel.channels.count, 2, "The row must stay while SwiftUI dismisses its link")
        waitForMainQueueTurn()
        XCTAssertEqual(viewModel.channels.map(\.cid), [otherChannel.cid])
    }

    func test_channelListOptimizedUpdates_whenSelectionCleared_resetsSkippedFlagAndDoesNotReapplyOnFurtherAppearances() {
        // Given
        let config = MessageListConfig(updateChannelsFromMessageList: false, iPadSplitViewEnabled: false)
        streamChat = StreamChat(chatClient: chatClient, utils: Utils(messageListConfig: config))
        let existingChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.selectedChannel = .init(channel: existingChannel, message: nil)
        let insertedChannel = ChatChannel.mockDMChannel()
        channelListController.simulate(
            channels: [insertedChannel, existingChannel],
            changes: [.insert(insertedChannel, index: IndexPath(item: 0, section: 0))]
        )
        XCTAssertEqual(viewModel.channels.count, 1, "Precondition failed: the update should be skipped while a channel is selected")
        waitForMainQueueTurn()

        var emissionCount = 0
        let cancellable = viewModel.$channels.dropFirst().sink { _ in emissionCount += 1 }

        // When: selection is popped, the queued update is applied on the next main-queue turn.
        viewModel.selectedChannel = nil
        waitForMainQueueTurn()

        // Then
        XCTAssertEqual(viewModel.channels.count, 2)
        XCTAssertEqual(emissionCount, 1, "The queued update should only be applied once")

        // When: more rows appear afterwards, simulating the user scrolling the list.
        viewModel.checkForChannels(index: 0)
        viewModel.checkForChannels(index: 1)
        viewModel.checkForChannels(index: 1)

        // Then: the skipped-updates flag should have been reset, so scrolling shouldn't
        // keep reassigning (and republishing) `channels` on every row appearance.
        XCTAssertEqual(emissionCount, 1, "channels should not be reassigned again once the queued update was applied")

        cancellable.cancel()
    }

    func test_channelListOptimizedUpdates_whenChannelAppears_resetsSkippedFlagAndDoesNotReapplyOnFurtherAppearances() {
        // Given
        let config = MessageListConfig(updateChannelsFromMessageList: false, iPadSplitViewEnabled: false)
        streamChat = StreamChat(chatClient: chatClient, utils: Utils(messageListConfig: config))
        let existingChannel = ChatChannel.mockDMChannel()
        let channelListController = makeChannelListController(channels: [existingChannel])
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil
        )
        viewModel.selectedChannel = .init(channel: existingChannel, message: nil)
        let insertedChannel = ChatChannel.mockDMChannel()
        channelListController.simulate(
            channels: [insertedChannel, existingChannel],
            changes: [.insert(insertedChannel, index: IndexPath(item: 0, section: 0))]
        )
        XCTAssertEqual(viewModel.channels.count, 1, "Precondition failed: the update should be skipped while a channel is selected")

        var emissionCount = 0
        let cancellable = viewModel.$channels.dropFirst().sink { _ in emissionCount += 1 }

        // When: a row appears (e.g. `onAppear`, without the selection ever being cleared).
        viewModel.checkForChannels(index: 0)

        // Then: the queued update is applied exactly once.
        XCTAssertEqual(viewModel.channels.count, 2)
        XCTAssertEqual(emissionCount, 1)

        // When: more rows appear afterwards, simulating the user scrolling the list.
        viewModel.checkForChannels(index: 1)
        viewModel.checkForChannels(index: 1)

        // Then: the skipped-updates flag should have been reset, so further appearances
        // shouldn't keep reassigning (and republishing) `channels`.
        XCTAssertEqual(emissionCount, 1, "channels should not be reassigned again once the queued update was applied")

        cancellable.cancel()
    }

    // MARK: - private

    private func waitForMainQueueTurn() {
        let turn = expectation(description: "Main queue turn")
        DispatchQueue.main.async { turn.fulfill() }
        wait(for: [turn], timeout: defaultTimeout)
    }

    private func makeChannelListController(
        channels: [ChatChannel] = []
    ) -> ChatChannelListController_Mock {
        let channelListController = ChatChannelListController_Mock.mock(client: chatClient)
        var chatChannels = [ChatChannel]()
        if channels.isEmpty {
            let channel = ChatChannel.mockDMChannel()
            chatChannels = [channel]
        } else {
            chatChannels = channels
        }
        channelListController.simulateInitial(channels: chatChannels, state: .initialized)
        return channelListController
    }

    private func makeDefaultChannelListVM(
        channels: [ChatChannel] = [],
        searchType: ChannelListSearchType = .messages
    ) -> ChatChannelListViewModel {
        let channelListController = makeChannelListController(channels: channels)
        let viewModel = ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: nil,
            searchType: searchType
        )
        return viewModel
    }
}

private final class ChatChannelSearchController_Mock: ChatChannelSearchController, @unchecked Sendable {
    static func mock(client: ChatClient) -> ChatChannelSearchController_Mock {
        .init(client: client)
    }

    var loadNextChannelsCallCount = 0
    override func loadNextChannels(
        limit: Int? = nil,
        completion: (@MainActor (Error?) -> Void)? = nil
    ) {
        loadNextChannelsCallCount += 1
        callback {
            completion?(nil)
        }
    }
}
