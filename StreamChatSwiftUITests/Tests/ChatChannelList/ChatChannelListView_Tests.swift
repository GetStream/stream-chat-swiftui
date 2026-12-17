//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor class ChatChannelListView_Tests: StreamChatTestCase {
    func test_chatChannelListView_snapshot() {
        // Given
        let controller = makeChannelListController()

        // When
        let view = ChatChannelListView(
            viewFactory: DefaultViewFactory.shared,
            channelListController: controller
        )
        .applyDefaultSize()

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_chatChannelListView_showChannelListDividerOnLastItem_snapshot() {
        // Given
        let controller = ChatChannelListController_Mock.mock(client: chatClient)
        controller.simulateInitial(
            channels: [
                .mock(cid: .unique, name: "Test 1"),
                .mock(cid: .unique, name: "Test 2"),
                .mock(cid: .unique, name: "Test 3")
            ],
            state: .initialized
        )

        // When enabled
        let utils = Utils(channelListConfig: .init(showChannelListDividerOnLastItem: true))
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let view = ChatChannelListView(
            viewFactory: DefaultViewFactory.shared,
            channelListController: controller
        )
        .applyDefaultSize()
        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision), named: "enabled")

        // When disabled
        let utilsWithoutLastItemDivider = Utils(channelListConfig: .init(showChannelListDividerOnLastItem: false))
        streamChat = StreamChat(chatClient: chatClient, utils: utilsWithoutLastItemDivider)
        let viewWithoutLastItemDivider = ChatChannelListView(
            viewFactory: DefaultViewFactory.shared,
            channelListController: controller
        )
        .applyDefaultSize()
        // Then
        assertSnapshot(matching: viewWithoutLastItemDivider, as: .image(perceptualPrecision: precision), named: "disabled")
    }

    func test_chatChannelListViewSansNavigation_snapshot() {
        // Given
        let controller = makeChannelListController()

        // When
        let view = NavigationView {
            ChatChannelListView(
                viewFactory: DefaultViewFactory.shared,
                channelListController: controller,
                embedInNavigationView: false
            )
        }
        .applyDefaultSize()

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_trailingSwipeActionsView_snapshot() {
        // Given
        let view = TrailingSwipeActionsView(
            channel: .mockDMChannel(),
            offsetX: 80,
            buttonWidth: 40,
            leftButtonTapped: { _ in },
            rightButtonTapped: { _ in }
        )
        .applyDefaultSize()

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_trailingSwipeActionsView_unmuted_snapshot() {
        // Given - channel is not muted, swipe action shows mute (speaker.slash) icon
        let channel = ChatChannel.mockDMChannel(ownCapabilities: [.muteChannel])
        let view = TrailingSwipeActionsView(
            channel: channel,
            offsetX: -160,
            buttonWidth: 80,
            leftButtonTapped: { _ in },
            rightButtonTapped: { _ in }
        )
        .frame(
            width: defaultScreenSize.width,
            height: 64
        )

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_trailingSwipeActionsView_muted_snapshot() {
        // Given - channel is muted, swipe action shows unmute (speaker.wave.2) icon
        let channel = ChatChannel.mockDMChannel(
            ownCapabilities: [.muteChannel],
            muteDetails: .init(createdAt: .unique, updatedAt: .unique, expiresAt: nil)
        )
        let view = TrailingSwipeActionsView(
            channel: channel,
            offsetX: -160,
            buttonWidth: 80,
            leftButtonTapped: { _ in },
            rightButtonTapped: { _ in }
        )
        .frame(
            width: defaultScreenSize.width,
            height: 64
        )

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_trailingSwipeActionsView_withoutMuteCapability_snapshot() {
        // Given - user lacks the mute channel capability, only the more actions button is shown
        let channel = ChatChannel.mockDMChannel()
        let view = TrailingSwipeActionsView(
            channel: channel,
            offsetX: -80,
            buttonWidth: 80,
            leftButtonTapped: { _ in },
            rightButtonTapped: { _ in }
        )
        .frame(
            width: defaultScreenSize.width,
            height: 64
        )

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_trailingSwipeActionsView_rightToLeft_snapshot() {
        // Given - in RTL, the action buttons should be aligned to the leading
        // (left) edge with the destructive/primary action appearing leftmost.
        let channel = ChatChannel.mockDMChannel(ownCapabilities: [.muteChannel])
        let view = TrailingSwipeActionsView(
            channel: channel,
            offsetX: -160,
            buttonWidth: 80,
            leftButtonTapped: { _ in },
            rightButtonTapped: { _ in }
        )
        .frame(
            width: defaultScreenSize.width,
            height: 64
        )
        .environment(\.layoutDirection, .rightToLeft)

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_channelListView_channelAvatarUpdated() {
        // Given
        let controller = makeChannelListController()

        // When
        let view = ChatChannelListView(
            viewFactory: ChannelAvatarViewFactory(),
            channelListController: controller
        )
        .applyDefaultSize()

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }
    
    func test_channelListView_themedNavigationBar() {
        // Given
        setThemedNavigationBarAppearance()
        let controller = makeChannelListController()

        // When
        let view = ChatChannelListView(
            channelListController: controller
        )
        .applyDefaultSize()

        // Then
        assertSnapshot(matching: view, as: .image(perceptualPrecision: precision))
    }

    func test_channelListView_splitView_preselectsAndCollapses() {
        // Given
        let controller = makeChannelListController()
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        let sizeClass = ChannelListSizeClassDriver(.regular)

        // When
        let host = showView(ChannelListSizeClassHost(driver: sizeClass) {
            ChatChannelListView(viewModel: viewModel, channelListController: controller)
        })
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))

        // Then
        XCTAssertEqual(viewModel.selectedChannel?.channel.cid, controller.channels.first?.cid)

        // When
        sizeClass.value = .compact
        host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))

        // Then
        viewModel.selectedChannel = nil
        viewModel.preselectChannelIfNeeded()
        XCTAssertNil(viewModel.selectedChannel)
    }

    func test_channelListView_whenUnifiedSearchIsPresentedWithoutText_showsUnifiedSearch() {
        // Given
        let controller = makeChannelListController()
        let viewModel = ChatChannelListViewModel(channelListController: controller, selectedChannelId: nil, searchType: .unified)
        let factory = UnifiedSearchRecordingFactory()
        _ = showView(
            ChatChannelListView(viewFactory: factory, viewModel: viewModel, channelListController: controller),
            size: CGSize(width: 390, height: 844)
        )
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertFalse(factory.showsUnifiedSearch)

        // When
        viewModel.isUnifiedSearchPresented = true
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))

        // Then
        XCTAssertTrue(viewModel.searchText.isEmpty)
        XCTAssertTrue(factory.showsUnifiedSearch)
    }

    func test_channelListView_whenMessageSearchIsPresentedWithoutText_showsTheChannelList() {
        // Given
        let controller = makeChannelListController()
        let viewModel = ChatChannelListViewModel(channelListController: controller, selectedChannelId: nil, searchType: .messages)
        let factory = UnifiedSearchRecordingFactory()
        _ = showView(
            ChatChannelListView(viewFactory: factory, viewModel: viewModel, channelListController: controller),
            size: CGSize(width: 390, height: 844)
        )
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertFalse(factory.showsUnifiedSearch)

        // When
        viewModel.isUnifiedSearchPresented = true
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))

        // Then
        XCTAssertFalse(factory.showsUnifiedSearch)
    }

    func test_channelListView_splitView_showsTheUnifiedSearchUserDestinationInTheDetailColumn() {
        // Given
        let controller = makeChannelListController()
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        let factory = UserDestinationRecordingFactory()
        _ = showView(
            ChannelListSizeClassHost(driver: ChannelListSizeClassDriver(.regular)) {
                ChatChannelListView(viewFactory: factory, viewModel: viewModel, channelListController: controller)
            },
            size: CGSize(width: 1024, height: 768)
        )
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))

        // When
        viewModel.selectedChannel = nil
        viewModel.unifiedSearchDestination = .user(
            UnifiedSearchUserDestinationOptions(user: .mock(id: "leia"), channelController: nil, isInSplitView: true)
        )
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))

        // Then
        XCTAssertEqual(factory.shownUser?.user.id, "leia")
        XCTAssertEqual(factory.shownUser?.isInSplitView, true)
    }

    func test_channelListView_splitView_showsTheUnifiedSearchMessageDestinationInTheDetailColumn() {
        // Given
        let controller = makeChannelListController()
        let viewModel = ChatChannelListViewModel(channelListController: controller)
        let factory = UserDestinationRecordingFactory()
        _ = showView(
            ChannelListSizeClassHost(driver: ChannelListSizeClassDriver(.regular)) {
                ChatChannelListView(viewFactory: factory, viewModel: viewModel, channelListController: controller)
            },
            size: CGSize(width: 1024, height: 768)
        )
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        let selectionInfo = ChannelSelectionInfo(
            channel: .mockDMChannel(),
            message: .mock(id: "message"),
            searchType: .messages
        )

        // When
        viewModel.selectedChannel = selectionInfo
        viewModel.unifiedSearchDestination = UnifiedSearchDestination(selectionInfo, isInSplitView: true)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))

        // Then
        XCTAssertEqual(factory.shownMessage?.message.id, "message")
        XCTAssertEqual(factory.shownMessage?.isInSplitView, true)
    }

    private func makeChannelListController() -> ChatChannelListController_Mock {
        let channelListController = ChatChannelListController_Mock.mock(client: chatClient)
        channelListController.simulateInitial(channels: mockChannels(), state: .initialized)
        return channelListController
    }

    private func mockChannels() -> [ChatChannel] {
        var channels = [ChatChannel]()
        for i in 0..<15 {
            let channel = ChatChannel.mockDMChannel(name: "test \(i)")
            channels.append(channel)
        }
        return channels
    }
}

private final class UnifiedSearchRecordingFactory: ViewFactory {
    @Injected(\.chatClient) var chatClient
    var styles = LiquidGlassStyles()
    var showsUnifiedSearch = false

    func makeChannelListUnifiedSearchView(options: ChannelListUnifiedSearchViewOptions) -> some View {
        Text("Unified search")
            .onAppear { self.showsUnifiedSearch = true }
            .onDisappear { self.showsUnifiedSearch = false }
    }
}

private final class UserDestinationRecordingFactory: ViewFactory {
    @Injected(\.chatClient) var chatClient
    var styles = LiquidGlassStyles()
    var shownUser: UnifiedSearchUserDestinationOptions?
    var shownMessage: UnifiedSearchMessageDestinationOptions?

    @ViewBuilder func makeUnifiedSearchDestination(options: UnifiedSearchDestinationOptions) -> some View {
        if let userDestination = options.userDestination {
            Text(userDestination.user.id)
                .onAppear { self.shownUser = userDestination }
        } else if let messageDestination = options.messageDestination {
            Text(messageDestination.message.id)
                .onAppear { self.shownMessage = messageDestination }
        } else {
            DefaultViewFactory.shared.makeUnifiedSearchDestination(options: options)
        }
    }
}

class ChannelAvatarViewFactory: ViewFactory {
    @Injected(\.chatClient) var chatClient
    var styles = LiquidGlassStyles()
    
    func makeChannelAvatarView(
        options: ChannelAvatarViewOptions
    ) -> some View {
        Circle()
            .fill(.red)
            .frame(width: options.size, height: options.size)
    }
}

class ChannelAvatarViewRegularFactory: ViewFactory {
    @Injected(\.chatClient) var chatClient
    var styles = RegularStyles()

    func makeChannelAvatarView(
        options: ChannelAvatarViewOptions
    ) -> some View {
        Circle()
            .fill(.red)
            .frame(width: options.size, height: options.size)
    }
}

final class ChannelListSizeClassDriver: ObservableObject {
    @Published var value: UserInterfaceSizeClass?

    init(_ value: UserInterfaceSizeClass?) {
        self.value = value
    }
}

struct ChannelListSizeClassHost<Content: View>: View {
    @ObservedObject var driver: ChannelListSizeClassDriver
    @ViewBuilder let content: () -> Content

    var body: some View {
        content().environment(\.horizontalSizeClass, driver.value)
    }
}
