//
// Copyright © 2027 Stream.io Inc. All rights reserved.
//

import Foundation
@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import SwiftUI
import XCTest

@MainActor class ViewFactory_Tests: StreamChatTestCase {
    private let message = ChatMessage.mock(
        id: .unique,
        cid: .unique,
        text: "test",
        author: .mock(id: .unique)
    )

    func test_viewFactory_makeChannelDestination_passesSplitViewState() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let selection = ChannelSelectionInfo(channel: .mockDMChannel(), message: nil)

        // When
        let splitView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions(isInSplitView: true))(selection)
        let stackView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions())(selection)

        // Then
        XCTAssertTrue(splitView.isInSplitView)
        XCTAssertFalse(stackView.isInSplitView)
    }

    func test_viewFactory_makeChannelDestination_opensThreadDirectlyForThreadReply() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let channel = ChatChannel.mockDMChannel()
        let cachedController = ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            chatChannel: channel
        )
        streamChat?.utils.channelControllerFactory.currentChannelController = cachedController
        let reply = ChatMessage.mock(id: .unique, cid: channel.cid, text: "reply", parentMessageId: .unique)
        let regular = ChatMessage.mock(id: .unique, cid: channel.cid, text: "regular")

        let directReplySelection = ChannelSelectionInfo(
            channel: channel,
            message: reply,
            threadReplyNavigation: .threadDirectly
        )
        let channelFirstReplySelection = ChannelSelectionInfo(
            channel: channel,
            message: reply,
            threadReplyNavigation: .channelThenThread
        )
        let channelOnlyReplySelection = ChannelSelectionInfo(
            channel: channel,
            message: reply,
            threadReplyNavigation: .channelOnly
        )
        let regularSelection = ChannelSelectionInfo(
            channel: channel,
            message: regular,
            threadReplyNavigation: .threadDirectly
        )

        // When
        let directReplyView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions())(directReplySelection)
        let channelFirstReplyView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions())(channelFirstReplySelection)
        let channelOnlyReplyView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions())(channelOnlyReplySelection)
        let regularView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions())(regularSelection)

        // Then
        XCTAssertTrue(directReplyView.isMessageThread)
        XCTAssertTrue(directReplyView.opensSentInChannel)
        XCTAssertFalse(channelFirstReplyView.isMessageThread)
        XCTAssertFalse(channelFirstReplyView.opensSentInChannel)
        XCTAssertFalse(channelOnlyReplyView.isMessageThread)
        XCTAssertFalse(channelOnlyReplyView.opensSentInChannel)
        XCTAssertFalse(regularView.isMessageThread)
        XCTAssertFalse(regularView.opensSentInChannel)
    }

    func test_opensSentInChannel_configuredByThreadEntryPoint() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let channel = ChatChannel.mockDMChannel()
        let parent = ChatMessage.mock(id: .unique, cid: channel.cid, text: "parent")
        let reply = ChatMessage.mock(id: .unique, cid: channel.cid, text: "reply", parentMessageId: parent.id)
        let thread = ChatThread.mock()

        // When
        let inChannelThread = viewFactory.makeMessageThreadDestination(
            options: MessageThreadDestinationOptions()
        )(channel, parent)
        let threadListDestination = viewFactory.makeThreadDestination(
            options: ThreadDestinationOptions()
        )(thread)
        let pinnedFromChannel = PinnedMessagesView(
            factory: viewFactory,
            channel: channel,
            shownFromMessageList: true
        ).makeMessageDestination(message: reply)
        let pinnedStandalone = PinnedMessagesView(
            factory: viewFactory,
            channel: channel,
            shownFromMessageList: false
        ).makeMessageDestination(message: reply)

        // Then
        XCTAssertFalse(inChannelThread.opensSentInChannel)
        XCTAssertTrue(threadListDestination.opensSentInChannel)
        XCTAssertFalse(pinnedFromChannel.opensSentInChannel)
        XCTAssertTrue(pinnedStandalone.opensSentInChannel)
    }

    func test_viewFactory_makeChannelDestination_fallsBackToChannelWhenUncached() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let channel = ChatChannel.mockDMChannel()
        let reply = ChatMessage.mock(id: .unique, cid: channel.cid, text: "reply", parentMessageId: .unique)
        let directReplySelection = ChannelSelectionInfo(
            channel: channel,
            message: reply,
            threadReplyNavigation: .threadDirectly
        )

        // When
        let destinationView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions())(directReplySelection)

        // Then
        XCTAssertFalse(destinationView.isMessageThread)
    }

    func test_viewFactory_makeChannelDestination_channelOnlyPreservesExistingControllerDelegate() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let channel = ChatChannel.mockDMChannel()
        let cachedController = ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            chatChannel: channel
        )
        streamChat?.utils.channelControllerFactory.currentChannelController = cachedController
        let liveViewModel = ChatChannelViewModel(channelController: cachedController)
        let originalDelegate = cachedController.delegate
        XCTAssertNotNil(originalDelegate)

        let reply = ChatMessage.mock(id: .unique, cid: channel.cid, text: "reply", parentMessageId: .unique)
        let channelOnlySelection = ChannelSelectionInfo(
            channel: channel,
            message: reply,
            threadReplyNavigation: .channelOnly
        )

        // When
        let destinationView = viewFactory.makeChannelDestination(options: ChannelDestinationOptions())(channelOnlySelection)
        let host = UIHostingController(rootView: destinationView)
        host.view.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
        host.view.layoutIfNeeded()

        // Then
        withExtendedLifetime(liveViewModel) {
            XCTAssertTrue(cachedController.delegate === originalDelegate)
            XCTAssertTrue(streamChat?.utils.channelControllerFactory.currentChannelController === cachedController)
        }
    }

    func test_viewFactory_makeEmptyChannelsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeEmptyChannelsView(options: EmptyChannelsViewOptions())

        // Then
        XCTAssert(view is EmptyChannelsView)
    }

    func test_viewFactory_makeLoadingView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeLoadingView(options: LoadingViewOptions())

        // Then
        XCTAssertNotNil(view)
    }

    func test_viewFactory_makeChannelListHeaderViewModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let viewModifier = viewFactory.makeChannelListHeaderViewModifier(options: ChannelListHeaderViewModifierOptions(title: "Test"))

        // Then
        XCTAssert(viewModifier is DefaultChannelListHeaderModifier)
    }

    func test_viewFactory_makeMoreChannelActionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let channel: ChatChannel = .mockDMChannel()

        // When
        let view = viewFactory.makeMoreChannelActionsView(
            options: MoreChannelActionsViewOptions(
                channel: channel,
                swipedChannelId: .constant(nil),
                onDismiss: {},
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(view is ModifiedContent<MoreChannelActionsView<DefaultViewFactory>, FittingSheetDetentModifier>)
    }

    func test_fittingSheetDetentConfiguration_resolvesDetentsForAllContentSizes() throws {
        guard #available(iOS 16.0, *) else {
            throw XCTSkip("PresentationDetent is available from iOS 16")
        }

        let unmeasured = FittingSheetDetentConfiguration.resolve(fittedHeight: 0, mediumHeight: 400)
        XCTAssertEqual(unmeasured, .init(detents: [.medium, .large], initialDetent: .medium))

        let belowMedium = FittingSheetDetentConfiguration.resolve(fittedHeight: 300, mediumHeight: 400)
        XCTAssertEqual(belowMedium, .init(detents: [.height(300), .medium], initialDetent: .height(300)))

        let betweenMediumAndLarge = FittingSheetDetentConfiguration.resolve(fittedHeight: 550, mediumHeight: 400)
        XCTAssertEqual(betweenMediumAndLarge, .init(detents: [.height(550), .large], initialDetent: .height(550)))

        let exceedsLarge = FittingSheetDetentConfiguration.resolve(fittedHeight: 900, mediumHeight: 400)
        XCTAssertEqual(exceedsLarge, .init(detents: [.medium, .large], initialDetent: .large))
    }
    
    func test_viewFactory_makeSearchResultsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeSearchResultsView(
            options: SearchResultsViewOptions(
                selectedChannel: .constant(nil),
                searchResults: [],
                loadingSearchResults: false,
                channelNaming: { _ in "Test" },
                onSearchResultTap: { _ in },
                onItemAppear: { _ in }
            )
        )
        
        // Then
        XCTAssert(view is SearchResultsView<DefaultViewFactory>)
    }

    func test_viewFactory_makeUserAvatarView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let user = ChatUser.mock(id: .unique)

        // When
        let view = viewFactory.makeUserAvatarView(options: UserAvatarViewOptions(user: user, size: AvatarSize.medium, showsIndicator: true))

        // Then
        XCTAssert(view is UserAvatar)
    }

    func test_viewFactory_makeChannelHeaderViewModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeChannelHeaderViewModifier(options: ChannelHeaderViewModifierOptions(channel: .mockDMChannel(), shouldShowTypingIndicator: false))

        // Then
        XCTAssert(view is DefaultChannelHeaderModifier<DefaultViewFactory>)
    }

    func test_viewFactory_makeMessageTextView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageTextView(
            options: MessageTextViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil),
                translationLanguage: nil
            )
        )

        // Then
        XCTAssert(view is MessageTextView<DefaultViewFactory>)
    }

    func test_viewFactory_makeMessageAttachmentsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageAttachmentsView(
            options: MessageAttachmentsViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil),
                translationLanguage: nil
            )
        )

        // Then
        XCTAssert(view is MessageAttachmentsView<DefaultViewFactory>)
    }

    func test_styles_makeMessageAttachmentsViewModifier() {
        // Given
        let styles = RegularStyles()

        // When
        let modifier = styles.makeMessageAttachmentsViewModifier(
            options: MessageAttachmentsViewModifierOptions(
                message: message,
                isFirst: true
            )
        )

        // Then
        XCTAssert(modifier is DefaultMessageAttachmentsViewModifier<RegularStyles>)
    }

    func test_styles_makeMessageAttachmentItemViewModifier() {
        // Given
        let styles = RegularStyles()

        // When
        let modifier = styles.makeMessageAttachmentItemViewModifier(
            options: MessageAttachmentItemViewModifierOptions(
                message: message,
                isFirst: true,
                attachmentType: .file
            )
        )

        // Then
        XCTAssert(modifier is DefaultMessageAttachmentItemViewModifier)
    }

    func test_styles_makeScheduledMessageComposerContainerModifier() {
        // Given
        let styles = RegularStyles()

        // When
        let modifier = styles.makeScheduledMessageComposerContainerModifier(
            options: ScheduledMessageComposerContainerModifierOptions()
        )

        // Then
        XCTAssert(modifier is DefaultScheduledMessageComposerContainerModifier)
    }

    func test_styles_makeScheduledMessageListActionsContainerModifier() {
        // Given
        let styles = RegularStyles()

        // When
        let modifier = styles.makeScheduledMessageListActionsContainerModifier(
            options: ScheduledMessageListActionsContainerModifierOptions()
        )

        // Then
        XCTAssert(modifier is DefaultScheduledMessageListActionsContainerModifier)
    }

    func test_viewFactory_makeImageAttachmentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeImageAttachmentView(
            options: ImageAttachmentViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is MessageMediaAttachmentsContainerView<DefaultViewFactory>)
    }

    func test_viewFactory_makeVideoAttachmentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeVideoAttachmentView(
            options: VideoAttachmentViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is MessageMediaAttachmentsContainerView<DefaultViewFactory>)
    }

    func test_viewFactory_makeGiphyAttachmentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeGiphyAttachmentView(
            options: GiphyAttachmentViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is GiphyAttachmentView<DefaultViewFactory>)
    }

    func test_viewFactory_makeLinkAttachmentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeLinkAttachmentView(
            options: LinkAttachmentViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is LinkAttachmentContainer<DefaultViewFactory>)
    }

    func test_viewFactory_makeFileAttachmentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeFileAttachmentView(
            options: FileAttachmentViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is FileAttachmentsContainer<DefaultViewFactory>)
    }

    func test_viewFactory_makeAudioAttachmentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeAudioAttachmentView(
            options: AudioAttachmentViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is AudioAttachmentContainerView<DefaultViewFactory>)
    }

    func test_viewFactory_makeDeletedMessageView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeDeletedMessageView(
            options: DeletedMessageViewOptions(
                message: message,
                isFirst: true,
                availableWidth: 300
            )
        )

        // Then
        XCTAssert(view is DeletedMessageView)
    }

    func test_viewFactory_makeCustomAttachmentViewType() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeCustomAttachmentViewType(
            options: CustomAttachmentViewTypeOptions(
                message: message,
                isFirst: true,
                availableWidth: 300,
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is EmptyView)
    }

    func test_viewFactory_makeGiphyBadgeViewType() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeGiphyBadgeViewType(options: GiphyBadgeViewTypeOptions(message: message, availableWidth: 300))

        // Then
        XCTAssert(view is GiphyBadgeView)
    }

    func test_viewFactory_makeCustomAttachmentPickerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeCustomAttachmentPickerView(
            options: CustomAttachmentPickerViewOptions(
                addedCustomAttachments: [],
                onCustomAttachmentTap: { _ in }
            )
        )

        // Then
        XCTAssert(view is EmptyView)
    }

    func test_viewFactory_makeCustomAttachmentPreviewView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeCustomAttachmentPreviewView(
            options: CustomAttachmentPreviewViewOptions(
                addedCustomAttachments: [],
                onCustomAttachmentTap: { _ in }
            )
        )

        // Then
        XCTAssert(view is EmptyView)
    }

    func test_viewFactory_makeFilePickerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeAttachmentFilePickerView(
            options: AttachmentFilePickerViewOptions(
                filePickerShown: .constant(false),
                onFilesPicked: { _ in }
            )
        )

        // Then
        XCTAssert(view is AttachmentFilePickerView)
    }

    func test_viewFactory_makeCameraPickerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeAttachmentCameraPickerView(
            options: AttachmentCameraPickerViewOptions(
                cameraPickerShown: .constant(false),
                cameraImageAdded: { _ in }
            )
        )

        // Then
        XCTAssert(view is AttachmentCameraPickerView)
    }

    func test_viewFactory_makeMessageActionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageActionsView(
            options: MessageActionsViewOptions(
                message: message,
                channel: .mockDMChannel(),
                onFinish: { _ in },
                onError: { _ in }
            )
        )

        // Then
        XCTAssert(view is MessageActionsView)
    }

    func test_viewFactory_makeMessageReactionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageReactionView(
            options: MessageReactionViewOptions(
                message: message,
                onTapGesture: {},
                onLongPressGesture: {}
            )
        )

        // Then
        XCTAssert(view is ReactionsContainer)
    }

    func test_viewFactory_makeReactionsOverlayView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeReactionsOverlayView(
            options: ReactionsOverlayViewOptions(
                channel: .mockDMChannel(),
                currentSnapshot: UIImage(systemName: "checkmark")!,
                messageDisplayInfo: .init(
                    message: message,
                    frame: .zero,
                    contentWidth: 300,
                    isFirst: true
                ),
                onBackgroundTap: {},
                onActionExecuted: { _ in }
            )
        )

        // Then
        XCTAssert(view is ReactionsOverlayView<DefaultViewFactory>)
    }

    func test_viewFactory_makeMessageThreadHeaderViewModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let viewModifier = viewFactory.makeMessageThreadHeaderViewModifier(options: MessageThreadHeaderViewModifierOptions())

        // Then
        XCTAssert(viewModifier is DefaultMessageThreadHeaderModifier)
    }

    func test_viewFactory_makeSendInChannelView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeSendInChannelView(
            options: SendInChannelViewOptions(
                showReplyInChannel: .constant(true)
            )
        )

        // Then
        XCTAssert(view is SendInChannelView)
    }

    func test_viewFactory_makeQuotedMessageView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeQuotedMessageView(
            options: .init(
                quotedMessage: message,
                outgoing: true
            )
        )

        // Then
        XCTAssert(view is QuotedMessageView<DefaultViewFactory>)
    }
    
    func test_viewFactory_makeChatQuotedMessageView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeChatQuotedMessageView(
            options: ChatQuotedMessageViewOptions(
                quotedMessage: message,
                parentMessage: .mock(),
                scrolledId: .constant(nil)
            )
        )

        // Then
        XCTAssert(view is ChatQuotedMessageView<DefaultViewFactory>)
    }

    func test_viewFactory_makeComposerQuotedMessageView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeComposerQuotedMessageView(
            options: .init(
                quotedMessage: message,
                onDismiss: {}
            )
        )

        // Then
        XCTAssert(view is ComposerQuotedMessageView<DefaultViewFactory>)
    }

    func test_viewFactory_makeSuggestionsContainerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeSuggestionsContainerView(options: SuggestionsContainerViewOptions(suggestions: [:]) { _ in })

        // Then
        XCTAssert(view is SuggestionsContainerView<DefaultViewFactory>)
    }

    func test_viewFactory_makeLeadingSwipeActionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeLeadingSwipeActionsView(
            options: LeadingSwipeActionsViewOptions(
                channel: .mockDMChannel(),
                offsetX: 80,
                buttonWidth: 40,
                swipedChannelId: .constant(nil),
                buttonTapped: { _ in }
            )
        )

        // Then
        XCTAssertEqual(ObjectIdentifier(type(of: view)), ObjectIdentifier(EmptyView.self))
    }

    func test_viewFactory_makeTrailingSwipeActionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeTrailingSwipeActionsView(
            options: TrailingSwipeActionsViewOptions(
                channel: .mockDMChannel(),
                offsetX: 80,
                buttonWidth: 40,
                swipedChannelId: .constant(nil),
                leftButtonTapped: { _ in },
                rightButtonTapped: { _ in }
            )
        )

        // Then
        XCTAssertEqual(ObjectIdentifier(type(of: view)), ObjectIdentifier(TrailingSwipeActionsView.self))
    }

    func test_viewFactory_makeMessageReadIndicatorView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageReadIndicatorView(
            options: MessageReadIndicatorViewOptions(
                channel: .mockDMChannel(),
                message: .mock(id: .unique, cid: .unique, text: "Test", author: .mock(id: .unique))
            )
        )

        // Then
        XCTAssert(view is MessageReadIndicatorView)
    }

    func test_viewFactory_makeMessagePlayedReceiptView() throws {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "",
            author: .mock(id: Self.currentUserId),
            isSentByCurrentUser: true,
            markGroups: [.played: MessageMarkGroup(count: 3, latestMarks: [])]
        )

        // When
        let view = viewFactory.makeMessagePlayedReceiptView(
            options: MessagePlayedReceiptViewOptions(channel: .mock(cid: .unique, memberCount: 5), message: message)
        )

        // Then
        let receipt = try XCTUnwrap(view as? MessagePlayedReceiptView)
        XCTAssertEqual(receipt.playedCount, 3)
        XCTAssertFalse(receipt.isOneToOne)
    }

    func test_viewFactory_makeMessageReadIndicatorView_whenMessageDelivered_showsDelivered() throws {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let date = Date(timeIntervalSince1970: 100)
        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Test",
            author: .mock(id: Self.currentUserId),
            createdAt: date.addingTimeInterval(-100),
            localState: nil,
            isSentByCurrentUser: true
        )
        let channel = ChatChannel.mock(
            cid: .unique,
            reads: [
                .mock(
                    lastReadAt: .distantPast,
                    lastReadMessageId: nil,
                    unreadMessagesCount: 0,
                    user: .mock(id: .unique),
                    lastDeliveredAt: date,
                    lastDeliveredMessageId: message.id
                )
            ]
        )

        // When
        let view = viewFactory.makeMessageReadIndicatorView(
            options: MessageReadIndicatorViewOptions(channel: channel, message: message)
        )

        // Then
        let indicator = try XCTUnwrap(view as? MessageReadIndicatorView)
        XCTAssertTrue(indicator.showDelivered)
        XCTAssertTrue(indicator.readUsers.isEmpty)
    }

    func test_viewFactory_makeMessageReadIndicatorView_whenMessageNotDelivered_doesNotShowDelivered() throws {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Test",
            author: .mock(id: Self.currentUserId),
            createdAt: Date(timeIntervalSince1970: 100),
            localState: nil,
            isSentByCurrentUser: true
        )
        let channel = ChatChannel.mock(cid: .unique)

        // When
        let view = viewFactory.makeMessageReadIndicatorView(
            options: MessageReadIndicatorViewOptions(channel: channel, message: message)
        )

        // Then
        let indicator = try XCTUnwrap(view as? MessageReadIndicatorView)
        XCTAssertFalse(indicator.showDelivered)
    }

    func test_viewFactory_makeSystemMessageView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeSystemMessageView(
            options: SystemMessageViewOptions(
                message: .mock(id: .unique, cid: .unique, text: "Test", author: .mock(id: .unique))
            )
        )

        // Then
        XCTAssert(view is SystemMessageView)
    }

    func test_viewFactory_makeChannelListFooterView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeChannelListFooterView(options: ChannelListFooterViewOptions())

        // Then
        XCTAssert(view is EmptyView)
    }

    func test_viewFactory_makeChannelListStickyFooterView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeChannelListStickyFooterView(options: ChannelListStickyFooterViewOptions())

        // Then
        XCTAssert(view is EmptyView)
    }

    func test_viewFactory_makeChannelListModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let modifier = viewFactory.styles.makeChannelListModifier(options: ChannelListModifierOptions())

        // Then
        XCTAssert(modifier is EmptyViewModifier)
    }

    func test_viewFactory_makeMessageListModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let modifier = viewFactory.styles.makeMessageListModifier(options: MessageListModifierOptions())

        // Then
        XCTAssert(modifier is EmptyViewModifier)
    }

    func test_viewFactory_makeMessageViewModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let modifier = viewFactory.styles.makeMessageViewModifier(
            for: MessageModifierInfo(
                message: message,
                isFirst: false
            )
        )

        // Then
        XCTAssert(modifier is MessageBubbleModifier)
    }

    func test_viewFactory_makeComposerViewModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let modifier = viewFactory.styles.makeComposerViewModifier(options: ComposerViewModifierOptions())

        // Then
        XCTAssert(modifier is ComposerBackgroundRegularViewModifier)
    }

    func test_viewFactory_makeMessageDateView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageDateView(options: MessageDateViewOptions(message: message))

        // Then
        XCTAssert(view is MessageDateView)
    }

    func test_viewFactory_makeMessageAuthorAndDateView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageAuthorAndDateView(options: MessageAuthorAndDateViewOptions(message: message))

        // Then
        XCTAssert(view is MessageAuthorAndDateView)
    }

    func test_viewFactory_makeChannelListContentModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let viewModifier = viewFactory.styles.makeChannelListContentModifier(options: ChannelListContentModifierOptions())

        // Then
        XCTAssert(viewModifier is EmptyViewModifier)
    }

    func test_viewFactory_makeMessageListDateIndicator() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageListDateIndicator(options: MessageListDateIndicatorViewOptions(date: Date()))

        // Then
        XCTAssert(view is DateIndicatorView)
    }

    func test_viewFactory_makeLastInGroupHeaderView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeLastInGroupHeaderView(options: LastInGroupHeaderViewOptions(message: message))

        // Then
        XCTAssert(view is EmptyView)
    }

    func test_viewFactory_makeEmojiTextView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeEmojiTextView(
            options: EmojiTextViewOptions(
                message: message,
                scrolledId: .constant(nil),
                isFirst: true
            )
        )

        // Then
        XCTAssert(view is EmojiTextView<DefaultViewFactory>)
    }

    func test_viewFactory_makeMessageRepliesView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeMessageRepliesView(
            options: MessageRepliesViewOptions(
                channel: ChatChannel.mockDMChannel(),
                message: message,
                replyCount: 2
            )
        )

        // Then
        XCTAssert(view is MessageRepliesView<DefaultViewFactory>)
    }
    
    func test_viewFactory_makeInlineTypingIndicatorView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeInlineTypingIndicatorView(
            options: TypingIndicatorViewOptions(
                channel: .mockDMChannel(),
                currentUserId: nil
            )
        )

        // Then
        XCTAssert(view is TypingIndicatorView)
    }
    
    func test_viewFactory_makeSubtitleTypingIndicatorView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeSubtitleTypingIndicatorView(
            options: SubtitleTypingIndicatorViewOptions(
                channel: .mockDMChannel()
            )
        )

        // Then
        XCTAssertNotNil(view)
    }

    func test_viewFactory_makeReactionsContentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeReactionsContentView(
            options: ReactionsContentViewOptions(
                message: .mock(),
                contentRect: .zero,
                onReactionTap: { _ in },
                onMoreReactionsTap: {}
            )
        )

        // Then
        XCTAssert(view is ReactionsOverlayContainer)
    }
    
    func test_viewFactory_makeNewMessagesDividerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeNewMessagesDividerView(
            options: NewMessagesDividerViewOptions(
                newMessagesStartId: .constant(nil),
                count: 2
            )
        )
        
        // Then
        XCTAssert(view is NewMessagesDivider)
    }

    func test_viewFactory_makeScheduledMessageChannelAvatarView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageChannelAvatarView(
            options: ScheduledMessageChannelAvatarViewOptions(
                channel: ScheduledMessage.mock().channel,
                size: AvatarSize.extraLarge
            )
        )

        // Then
        XCTAssert(view is ChannelAvatar)
    }

    func test_viewFactory_makeScheduledMessageListView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageListView(
            options: ScheduledMessageListViewOptions(channelController: chatClient.channelController(for: .unique))
        )

        // Then
        XCTAssert(String(describing: type(of: view)).contains("ScheduledMessageListView"))
    }

    func test_viewFactory_makeScheduledMessageListActionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageListActionsView(
            options: ScheduledMessageListActionsViewOptions(scheduledMessage: .mock(id: "scheduled"), actions: [])
        )

        // Then
        XCTAssert(String(describing: type(of: view)).contains("ScheduledMessageListActionsView"))
    }

    func test_viewFactory_makeScheduledMessagesBannerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessagesBannerView(
            options: ScheduledMessagesBannerViewOptions(
                scheduledMessages: [.mock(status: .scheduled), .mock(status: .scheduled)],
                channelCount: 2,
                channelLimit: nil,
                onTap: {}
            )
        )

        // Then
        XCTAssert(view is ScheduledMessagesBannerView)
    }

    func test_viewFactory_makeEmptyScheduledMessagesView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeEmptyScheduledMessagesView(options: EmptyScheduledMessagesViewOptions())

        // Then
        XCTAssert(view is ModifiedContent<EmptyContentView, AccessibilityAttachmentModifier>)
    }

    func test_viewFactory_makeScheduledMessageListDividerItem() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageListDividerItem(options: ScheduledMessageListDividerItemOptions())

        // Then
        XCTAssert(String(describing: type(of: view)).contains("Divider"))
    }

    func test_viewFactory_makeScheduledMessageListErrorView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageListErrorView(options: ScheduledMessageListErrorViewOptions(onRetry: {}))

        // Then
        XCTAssert(view is ModifiedContent<EmptyContentView, AccessibilityAttachmentModifier>)
    }

    func test_viewFactory_makeScheduledMessageListHeaderViewModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let modifier = viewFactory.makeScheduledMessageListHeaderViewModifier(
            options: ScheduledMessageListHeaderViewModifierOptions(title: "Scheduled")
        )

        // Then
        XCTAssert(modifier is ChatThreadListHeaderViewModifier)
    }

    func test_viewFactory_makeScheduledMessageListItem() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageListItem(
            options: ScheduledMessageListItemOptions(scheduledMessage: .mock(), failureText: "")
        )

        // Then
        XCTAssert(view is ScheduledMessageListItem<DefaultViewFactory>)
    }

    func test_viewFactory_makeScheduledMessageListLoadingView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageListLoadingView(options: ScheduledMessageListLoadingViewOptions())

        // Then
        XCTAssert(view is ScheduledMessageListLoadingView)
    }

    func test_viewFactory_makeThreadRepliesDividerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeThreadRepliesDividerView(
            options: ThreadRepliesDividerViewOptions(replyCount: 5)
        )
        
        // Then
        XCTAssert(view is ThreadRepliesDivider)
    }
    
    func test_viewFactory_makeComposerTextInputView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeComposerTextInputView(
            options: ComposerTextInputViewOptions(
                text: .constant("test"),
                height: .constant(40),
                selectedRangeLocation: .constant(0),
                placeholder: "Message",
                editable: true,
                maxMessageLength: nil,
                currentHeight: 40,
                onImagePasted: { _ in }
            )
        )
        
        // Then
        XCTAssert(view is ComposerTextInputView)
    }

    func test_viewFactory_makeSendMessageButton() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeSendMessageButton(
            options: SendMessageButtonOptions(
                enabled: true,
                onTap: {}
            )
        )

        // Then
        XCTAssert(view is SendMessageButton)
    }

    func test_viewFactory_makeConfirmEditButton() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeConfirmEditButton(
            options: ConfirmEditButtonOptions(
                enabled: true,
                onTap: {}
            )
        )

        // Then
        XCTAssert(view is ConfirmEditButton)
    }

    func test_viewFactory_makeAttachmentCommandsPickerView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeAttachmentCommandsPickerView(
            options: AttachmentCommandsPickerViewOptions(
                onCommandSelected: { _ in }
            )
        )

        // Then
        XCTAssert(view is AttachmentCommandsPickerView)
    }
    
    func test_viewFactory_makeMessageListContainerModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let modifier = viewFactory.styles.makeMessageListContainerModifier(options: MessageListContainerModifierOptions())

        // Then
        XCTAssert(modifier is EmptyViewModifier)
    }
    
    func test_viewFactory_makeBottomReactionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeBottomReactionsView(
            options: ReactionsBottomViewOptions(
                message: .mock(),
                showsAllInfo: true,
                onTap: {},
                onLongPress: {}
            )
        )

        // Then
        XCTAssert(view is ReactionsContainer)
    }
    
    func test_viewFactory_makeComposerVoiceRecordingInputView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeComposerVoiceRecordingInputView(
            options: ComposerVoiceRecordingInputViewOptions(
                recordingState: .recording,
                audioRecordingInfo: .initial,
                pendingAudioRecordingURL: nil,
                gestureLocation: .zero,
                stopRecording: {},
                confirmRecording: {},
                discardRecording: {},
                previewRecording: {}
            )
        )
        
        // Then
        XCTAssert(view is ComposerVoiceRecordingInputView<DefaultViewFactory>)
    }
    
    func test_viewFactory_makeChannelLoadingView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeChannelLoadingView(options: ChannelLoadingViewOptions())

        // Then
        XCTAssert(view is LoadingView)
    }

    func test_viewFactory_makeChannelErrorView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeChannelErrorView(options: ChannelErrorViewOptions(onRetry: {}))

        // Then
        XCTAssert(view is ModifiedContent<EmptyContentView, AccessibilityAttachmentModifier>)
    }
    
    func test_viewFactory_makePollView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makePollView(
            options: PollViewOptions(
                message: .mock(),
                poll: Poll.mock(),
                isFirst: true,
                availableWidth: 256
            )
        )
        
        // Then
        XCTAssert(view is PollAttachmentView<DefaultViewFactory>)
    }
    
    func test_viewFactory_makeChannelAvatarView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeChannelAvatarView(
            options: ChannelAvatarViewOptions(
                channel: .mockNonDMChannel(),
                size: AvatarSize.medium
            )
        )
        
        // Then
        XCTAssert(view is ChannelAvatar)
    }
    
    func test_viewFactory_makeMediaViewer() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeMediaViewer(
            options: MediaViewerOptions(
                mediaAttachments: [],
                message: .mock(),
                isShown: .constant(true),
                options: .init(selectedIndex: 0)
            )
        )
            
        // Then
        XCTAssert(view is MediaViewer<DefaultViewFactory>)
    }
    
    func test_viewFactory_makeMediaViewerToolbarModifier() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let modifier = viewFactory.makeMediaViewerToolbarModifier(
            options: MediaViewerToolbarModifierOptions(
                title: .unique,
                subtitle: .unique,
                isShown: .constant(true)
            )
        )

        // Then
        XCTAssert(modifier is MediaViewerToolbarModifier)
    }

    func test_viewFactory_makeMemberAddView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        
        // When
        let view = viewFactory.makeMemberAddView(
            options: MemberAddViewOptions(
                options: .init(loadedUserIds: []),
                onConfirm: { _ in }
            )
        )
        
        // Then
        XCTAssert(view is MemberAddView<DefaultViewFactory>)
    }

    func test_viewFactory_makeChannelInfoActionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let viewModel = ChatChannelInfoViewModel(channel: .mockDMChannel())

        // When
        let view = viewFactory.makeChannelInfoActionsView(
            options: ChannelInfoActionsViewOptions(
                viewModel: viewModel,
                leaveConversation: {}
            )
        )

        // Then
        XCTAssert(view is ChannelInfoActionsView)
    }

    func test_viewFactory_makeStreamTextView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeStreamTextView(options: .init(message: message, translationLanguage: nil))

        // Then
        XCTAssert(view is StreamTextView)
    }

    func test_viewFactory_makeAttachmentTextView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeAttachmentTextView(options: .init(message: message, availableWidth: 300, translationLanguage: nil))

        // Then
        XCTAssert(view is AttachmentTextView<DefaultViewFactory>)
    }

    func test_viewFactory_makeScheduledMessageComposerActionsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageComposerActionsView(
            options: ScheduledMessageComposerActionsViewOptions(
                channel: .mockDMChannel(),
                usage: nil,
                actions: [],
                onDismiss: {}
            )
        )

        // Then
        XCTAssert(String(describing: type(of: view)).contains("ScheduledMessageComposerActionsView"))
    }

    func test_viewFactory_makeScheduledMessageCustomTimeView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeScheduledMessageCustomTimeView(
            options: ScheduledMessageCustomTimeViewOptions(
                channelController: chatClient.channelController(for: .unique),
                usage: nil,
                preview: ScheduledMessagePreview(title: "Message to General", subtitle: "Hello"),
                onSchedule: { _ in },
                onDismiss: {}
            )
        )

        // Then
        XCTAssert(String(describing: type(of: view)).contains("ScheduledMessageCustomTimeView"))
    }

    func test_viewFactory_makeReactionsDetailView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeReactionsDetailView(
            options: ReactionsDetailViewOptions(message: message)
        )

        // Then
        XCTAssert(view is ReactionsDetailView<DefaultViewFactory>)
    }

    func test_viewFactory_makeMessageTopView() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let channel = ChatChannel.mockDMChannel()
        let viewModel = MessageViewModel(message: message, channel: channel)

        // When
        let view = viewFactory.makeMessageTopView(
            options: MessageTopViewOptions(
                message: message,
                channel: channel,
                messageViewModel: viewModel
            )
        )

        // Then
        XCTAssert(view is MessageTopView)
    }

    func test_viewFactory_makeUnifiedSearchContentView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeUnifiedSearchContentView(
            options: UnifiedSearchContentViewOptions(viewModel: UnifiedSearchViewModel())
        )

        // Then
        XCTAssert(
            view is ModifiedContent<
                UnifiedSearchContentView<DefaultViewFactory, EmptyView, EmptyView>,
                UnifiedSearchContainerViewModifier
            >
        )
    }

    func test_viewFactory_makeUnifiedSearchSection() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeUnifiedSearchSection(options: sectionOptions)

        // Then
        XCTAssert(view is UnifiedSearchSectionView<UnifiedSearchRowView<DefaultViewFactory>>)
    }

    func test_viewFactory_makeChannelListUnifiedSearchView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeChannelListUnifiedSearchView(
            options: ChannelListUnifiedSearchViewOptions(searchText: "Mateo")
        )

        // Then
        XCTAssert(view is UnifiedSearchResultsView<DefaultViewFactory>)
    }

    func test_viewFactory_makeUnifiedSearchEntityResultsView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeUnifiedSearchEntityResultsView(
            options: UnifiedSearchEntityResultsViewOptions(entity: .messages, viewModel: UnifiedSearchViewModel())
        )

        // Then
        XCTAssert(
            view is ModifiedContent<
                UnifiedSearchEntityResultsView<DefaultViewFactory>,
                UnifiedSearchContainerViewModifier
            >
        )
    }

    func test_viewFactory_makeUnifiedSearchDestination_channelIsInSplitView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeUnifiedSearchDestination(
            options: UnifiedSearchDestinationOptions(
                channelDestination: UnifiedSearchChannelDestinationOptions(channel: .mockDMChannel(), isInSplitView: true)
            )
        )

        // Then
        XCTAssertEqual(
            (view as? UnifiedSearchDestinationView<DefaultViewFactory>)?.options.channelDestination?.isInSplitView,
            true
        )
    }

    func test_viewFactory_makeUnifiedSearchDestination_messageIsNotInSplitView() {
        // Given
        let viewFactory = DefaultViewFactory.shared

        // When
        let view = viewFactory.makeUnifiedSearchDestination(
            options: UnifiedSearchDestinationOptions(
                messageDestination: UnifiedSearchMessageDestinationOptions(message: .mock(), channel: .mockDMChannel())
            )
        )

        // Then
        XCTAssertEqual(
            (view as? UnifiedSearchDestinationView<DefaultViewFactory>)?.options.messageDestination?.isInSplitView,
            false
        )
    }

    func test_viewFactory_makeUnifiedSearchDestination_user() {
        // Given
        let viewFactory = DefaultViewFactory.shared
        let user = ChatUser.mock(id: .unique)

        // When
        let view = viewFactory.makeUnifiedSearchDestination(
            options: UnifiedSearchDestinationOptions(
                userDestination: UnifiedSearchUserDestinationOptions(user: user, channelController: nil)
            )
        )

        // Then
        XCTAssertEqual(
            (view as? UnifiedSearchDestinationView<DefaultViewFactory>)?.options.userDestination?.user.id,
            user.id
        )
    }

    private var sectionOptions: UnifiedSearchSectionOptions {
        UnifiedSearchSectionOptions(
            entity: .messages,
            viewModel: UnifiedSearchViewModel(),
            title: "Messages",
            onShowAllResults: {},
            showsHeader: true,
            showsLoadingRows: false,
            error: nil,
            previewLimit: 3,
            selection: .constant(UnifiedSearchSelection()),
            navigation: UnifiedSearchNavigationHandlers()
        )
    }
}

extension ChannelAction: @retroactive Equatable {
    public static func == (lhs: ChannelAction, rhs: ChannelAction) -> Bool {
        lhs.id == rhs.id
    }
}
