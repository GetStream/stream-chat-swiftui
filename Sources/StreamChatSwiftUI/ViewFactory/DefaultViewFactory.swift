//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Photos
import StreamChat
import SwiftUI

/// Default implementations for the `ViewFactory`.
extension ViewFactory {
    // MARK: channels
    
    public func makeEmptyChannelsView(options: EmptyChannelsViewOptions) -> some View {
        EmptyChannelsView()
    }
    
    public func makeLoadingView(options: LoadingViewOptions) -> some View {
        RedactedLoadingView(factory: self)
    }
    
    public func navigationBarDisplayMode() -> NavigationBarItem.TitleDisplayMode {
        .inline
    }
    
    public func makeChannelListHeaderViewModifier(
        options: ChannelListHeaderViewModifierOptions
    ) -> some ChannelListHeaderViewModifier {
        DefaultChannelListHeaderModifier(title: options.title)
    }
    
    public func makeMoreChannelActionsView(
        options: MoreChannelActionsViewOptions
    ) -> some View {
        let actions = InjectedValues[\.utils].channelListConfig.supportedMoreChannelActions(
            SupportedMoreChannelActionsOptions(
                channel: options.channel,
                onDismiss: options.onDismiss,
                onError: options.onError
            )
        )
        return MoreChannelActionsView(
            factory: self,
            channel: options.channel,
            channelActions: actions,
            swipedChannelId: options.swipedChannelId,
            onDismiss: options.onDismiss
        )
        .modifier(PresentationDetentsModifier(
            sheetSizes: [.custom(actions.count > 3 ? 250 : 200), .medium])
        )
    }
    
    public func makeChannelListItem(
        options: ChannelListItemOptions<ChannelDestination>
    ) -> some View {
        let utils = InjectedValues[\.utils]
        let listItem = ChatChannelNavigatableListItem(
            channel: options.channel,
            channelListItem: ChatChannelListItem(
                factory: self,
                channel: options.channel,
                channelName: options.channelName,
                isSelected: options.selectedChannel.wrappedValue?.channel.cid == options.channel.cid,
                disabled: options.disabled,
                onItemTap: options.onItemTap
            ),
            channelDestination: options.channelDestination,
            selectedChannel: options.selectedChannel,
            handleTabBarVisibility: utils.messageListConfig.handleTabBarVisibility
        )
        return ChatChannelSwipeableListItem(
            factory: self,
            channelListItem: listItem,
            swipedChannelId: options.swipedChannelId,
            channel: options.channel,
            numberOfTrailingItems: options.channel.ownCapabilities.contains(.muteChannel) ? 2 : 1,
            trailingRightButtonTapped: options.trailingSwipeRightButtonTapped,
            trailingLeftButtonTapped: options.trailingSwipeLeftButtonTapped,
            leadingSwipeButtonTapped: options.leadingSwipeButtonTapped
        )
    }
    
    public func makeChannelAvatarView(
        options: ChannelAvatarViewOptions
    ) -> some View {
        ChannelAvatar(
            channel: options.channel,
            size: options.size,
            indicator: options.showsIndicator ? options.channel.defaultAvatarIndicator : .none,
            showsBorder: options.showsBorder
        )
    }
    
    public func makeChannelListBackground(options: ChannelListBackgroundOptions) -> some View {
        Color(InjectedValues[\.colors].backgroundCoreApp)
            .edgesIgnoringSafeArea(.bottom)
    }

    public func makeChannelListItemBackground(
        options: ChannelListItemBackgroundOptions
    ) -> some View {
        let colors = InjectedValues[\.colors]
        return Color(colors.backgroundCoreElevation0)
    }

    public func makeChannelListDividerItem(options: ChannelListDividerItemOptions) -> some View {
        Divider()
    }
    
    public func makeTrailingSwipeActionsView(
        options: TrailingSwipeActionsViewOptions
    ) -> TrailingSwipeActionsView {
        TrailingSwipeActionsView(
            channel: options.channel,
            offsetX: options.offsetX,
            buttonWidth: options.buttonWidth,
            leftButtonTapped: options.leftButtonTapped,
            rightButtonTapped: options.rightButtonTapped
        )
    }
    
    public func makeLeadingSwipeActionsView(
        options: LeadingSwipeActionsViewOptions
    ) -> EmptyView {
        EmptyView()
    }
    
    public func makeChannelListTopView(
        options: ChannelListTopViewOptions
    ) -> some View {
        EmptyView()
    }

    public func makeChannelListFooterView(options: ChannelListFooterViewOptions) -> some View {
        EmptyView()
    }
    
    public func makeChannelListStickyFooterView(options: ChannelListStickyFooterViewOptions) -> some View {
        EmptyView()
    }
    
    public func makeSearchResultsView(
        options: SearchResultsViewOptions
    ) -> some View {
        SearchResultsView(
            factory: self,
            selectedChannel: options.selectedChannel,
            searchResults: options.searchResults,
            loadingSearchResults: options.loadingSearchResults,
            channelNaming: options.channelNaming,
            onSearchResultTap: options.onSearchResultTap,
            onItemAppear: options.onItemAppear
        )
    }
    
    public func makeChannelListSearchResultItem(
        options: ChannelListSearchResultItemOptions<ChannelDestination>
    ) -> some View {
        SearchResultItem(
            factory: self,
            searchResult: options.searchResult,
            channelName: options.channelName,
            onSearchResultTap: options.onSearchResultTap,
            channelDestination: options.channelDestination
        )
    }
    
    // MARK: messages
    
    public func makeChannelDestination(options: ChannelDestinationOptions) -> @MainActor (ChannelSelectionInfo) -> ChatChannelView<Self> {
        { [unowned self] selectionInfo in
            let controller = InjectedValues[\.utils]
                .channelControllerFactory
                .makeChannelController(for: selectionInfo.channel.cid)
            return ChatChannelView(
                viewFactory: self,
                channelController: controller,
                scrollToMessage: selectionInfo.message,
                isInSplitView: options.isInSplitView,
                initialChannel: selectionInfo.channel
            )
        }
    }
    
    public func makeMessageThreadDestination(options: MessageThreadDestinationOptions) -> @MainActor (ChatChannel, ChatMessage) -> ChatChannelView<Self> {
        { [unowned self] channel, message in
            let channelController = InjectedValues[\.utils]
                .channelControllerFactory
                .makeChannelController(for: channel.cid)
            let messageController = chatClient.messageController(
                cid: channel.cid,
                messageId: message.id
            )
            return ChatChannelView(
                viewFactory: self,
                channelController: channelController,
                messageController: messageController,
                scrollToMessage: message
            )
        }
    }

    public func makeEmptyMessagesView(
        options: EmptyMessagesViewOptions
    ) -> some View {
        Color(InjectedValues[\.colors].backgroundCoreApp)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityIdentifier("EmptyMessagesView")
    }
    
    public func makeUserAvatarView(options: UserAvatarViewOptions) -> some View {
        UserAvatar(
            user: options.user,
            size: options.size,
            indicator: options.showsIndicator ? (options.user.isOnline ? .online : .offline) : .none,
            showsBorder: options.showsBorder
        )
    }
        
    public func makeChannelHeaderViewModifier(
        options: ChannelHeaderViewModifierOptions
    ) -> some ChatChannelHeaderViewModifier {
        DefaultChannelHeaderModifier(
            factory: self,
            channel: options.channel,
            shouldShowTypingIndicator: options.shouldShowTypingIndicator
        )
    }
    
    public func makeChannelBarsVisibilityViewModifier(options: ChannelBarsVisibilityViewModifierOptions) -> some ViewModifier {
        ChangeChannelBarsVisibilityModifier(shouldShow: options.shouldShow)
    }
    
    public func makeChannelLoadingView(options: ChannelLoadingViewOptions) -> some View {
        LoadingView()
    }

    public func makeChannelLoadErrorView(options: ChannelLoadErrorViewOptions) -> some View {
        EmptyContentView(
            image: InjectedValues[\.images].noContent,
            title: L10n.Channel.Load.Error.title,
            description: L10n.Channel.Load.Error.message,
            action: EmptyContentAction(title: L10n.Channel.Load.Error.retry, action: options.onRetry)
        )
        .accessibilityIdentifier("ChatChannelLoadErrorView")
    }

    public func makeUncreatedChannelEmptyView(options: UncreatedChannelEmptyViewOptions) -> some View {
        makeMessageListBackground(options: MessageListBackgroundOptions(isInThread: false))
    }

    public func makeUncreatedChannelHeaderViewModifier(
        options: UncreatedChannelHeaderViewModifierOptions
    ) -> some ViewModifier {
        DefaultUncreatedChannelHeaderModifier(members: options.members, memberIds: options.memberIds)
    }
    
    public func makeMessageThreadHeaderViewModifier(options: MessageThreadHeaderViewModifierOptions) -> some MessageThreadHeaderViewModifier {
        DefaultMessageThreadHeaderModifier()
    }
    
    public func makeMessageListBackground(
        options: MessageListBackgroundOptions
    ) -> some View {
        Color(InjectedValues[\.colors].backgroundCoreApp)
    }
    
    public func makeMessageItemView(
        options: MessageItemViewOptions
    ) -> some View {
        MessageItemView(
            factory: self,
            channel: options.channel,
            message: options.message,
            width: options.width,
            showsAllInfo: options.showsAllInfo,
            shownAsPreview: options.shownAsPreview,
            isInThread: options.isInThread,
            isLast: options.isLast,
            scrolledId: options.scrolledId,
            quotedMessage: options.quotedMessage,
            onLongPress: options.onLongPress,
            viewModel: options.viewModel
        )
    }
    
    public func makeMessageTextView(
        options: MessageTextViewOptions
    ) -> some View {
        MessageTextView(
            factory: self,
            message: options.message,
            isFirst: options.isFirst,
            scrolledId: options.scrolledId,
            translationLanguage: options.translationLanguage
        )
    }
    
    public func makeMessageDateView(options: MessageDateViewOptions) -> some View {
        MessageDateView(message: options.message, usesInvertedStyle: options.usesInvertedStyle)
    }
    
    public func makeMessageAuthorAndDateView(options: MessageAuthorAndDateViewOptions) -> some View {
        MessageAuthorAndDateView(message: options.message, usesInvertedStyle: options.usesInvertedStyle)
    }
    
    public func makeLastInGroupHeaderView(options: LastInGroupHeaderViewOptions) -> some View {
        EmptyView()
    }

    public func makeMessageTopView(
        options: MessageTopViewOptions
    ) -> some View {
        MessageTopView(
            message: options.message,
            channel: options.channel,
            messageViewModel: options.messageViewModel,
            usesInvertedStyle: options.usesInvertedStyle
        )
    }

    public func makeMessageAttachmentsView(
        options: MessageAttachmentsViewOptions
    ) -> some View {
        @Injected(\.utils) var utils
        return MessageAttachmentsView(
            factory: self,
            message: options.message,
            width: min(options.availableWidth, utils.messageListConfig.attachmentPreviewWidth),
            isFirst: options.isFirst,
            scrolledId: options.scrolledId,
            translationLanguage: options.translationLanguage,
            channel: options.channel
        )
    }

    public func makeImageAttachmentView(
        options: ImageAttachmentViewOptions
    ) -> some View {
        MessageMediaAttachmentsContainerView(
            factory: self,
            message: options.message,
            width: options.availableWidth,
            isFirst: options.isFirst
        )
    }

    public func makeGiphyAttachmentView(
        options: GiphyAttachmentViewOptions
    ) -> some View {
        @Injected(\.utils) var utils
        return GiphyAttachmentView(
            factory: self,
            message: options.message,
            width: min(options.availableWidth, utils.messageListConfig.attachmentPreviewWidth),
            isFirst: options.isFirst,
            scrolledId: options.scrolledId
        )
    }

    public func makeLinkAttachmentView(
        options: LinkAttachmentViewOptions
    ) -> some View {
        @Injected(\.utils) var utils
        return LinkAttachmentContainer(
            factory: self,
            message: options.message,
            width: min(options.availableWidth, utils.messageListConfig.attachmentPreviewWidth),
            isFirst: options.isFirst,
            scrolledId: options.scrolledId
        )
    }

    public func makeFileAttachmentView(
        options: FileAttachmentViewOptions
    ) -> some View {
        FileAttachmentsContainer(
            factory: self,
            message: options.message,
            width: options.availableWidth,
            isFirst: options.isFirst,
            scrolledId: options.scrolledId
        )
    }

    public func makeVideoAttachmentView(
        options: VideoAttachmentViewOptions
    ) -> some View {
        MessageMediaAttachmentsContainerView(
            factory: self,
            message: options.message,
            width: options.availableWidth,
            isFirst: options.isFirst
        )
    }
    
    public func makeMediaViewer(
        options: MediaViewerOptions
    ) -> some View {
        MediaViewer(
            viewFactory: self,
            mediaAttachments: options.mediaAttachments,
            author: options.message.author,
            isShown: options.isShown,
            selected: options.options.selectedIndex,
            message: options.message
        )
    }
    
    public func makeMediaViewerToolbarModifier(
        options: MediaViewerToolbarModifierOptions
    ) -> some ViewModifier {
        MediaViewerToolbarModifier(
            title: options.title,
            subtitle: options.subtitle,
            isShown: options.isShown
        )
    }

    public func makeMediaViewerFooterView(
        options: MediaViewerFooterViewOptions
    ) -> some View {
        MediaViewerFooterView(
            shareContent: options.shareContent,
            shareFallbackURL: options.shareFallbackURL,
            selected: options.selected,
            totalCount: options.totalCount,
            gridShown: options.gridShown
        )
    }

    public func makeDeletedMessageView(
        options: DeletedMessageViewOptions
    ) -> some View {
        DeletedMessageView(
            message: options.message,
            isFirst: options.isFirst
        )
    }
    
    public func makeSystemMessageView(
        options: SystemMessageViewOptions
    ) -> some View {
        SystemMessageView(message: options.message.text)
    }
    
    public func makeEmojiTextView(
        options: EmojiTextViewOptions
    ) -> some View {
        EmojiTextView(
            factory: self,
            message: options.message,
            scrolledId: options.scrolledId,
            isFirst: options.isFirst
        )
    }
    
    public func makeCustomAttachmentViewType(
        options: CustomAttachmentViewTypeOptions
    ) -> some View {
        EmptyView()
    }
    
    public func makeScrollToBottomButton(
        options: ScrollToBottomButtonOptions
    ) -> some View {
        ScrollToBottomButton(
            factory: self,
            unreadCount: options.unreadCount,
            onScrollToBottom: options.onScrollToBottom
        )
    }
    
    public func makeDateIndicatorView(options: DateIndicatorViewOptions) -> some View {
        DateIndicatorView(dateString: options.dateString)
    }
    
    public func makeMessageListDateIndicator(options: MessageListDateIndicatorViewOptions) -> some View {
        DateIndicatorView(date: options.date)
    }
    
    public func makeInlineTypingIndicatorView(
        options: TypingIndicatorViewOptions
    ) -> some View {
        let users = Array(options.channel.currentlyTypingUsersFiltered(currentUserId: options.currentUserId))
        let typingText = options.channel.typingIndicatorString(currentUserId: options.currentUserId)
        return TypingIndicatorView(users: users, typingText: typingText)
    }
    
    public func makeSubtitleTypingIndicatorView(
        options: SubtitleTypingIndicatorViewOptions
    ) -> some View {
        SubtitleTypingIndicatorView(channel: options.channel)
    }
    
    public func makeGiphyBadgeViewType(
        options: GiphyBadgeViewTypeOptions
    ) -> some View {
        GiphyBadgeView()
    }
    
    public func makeMessageRepliesView(
        options: MessageRepliesViewOptions
    ) -> some View {
        MessageRepliesView(
            factory: self,
            channel: options.channel,
            message: options.message,
            replyCount: options.replyCount,
            usesInvertedStyle: options.usesInvertedStyle
        )
    }
    
    public func makeMessageComposerViewType(
        options: MessageComposerViewTypeOptions
    ) -> MessageComposerView<Self> {
        MessageComposerView(
            viewFactory: self,
            channelController: options.channelController,
            messageController: options.messageController,
            quotedMessage: options.quotedMessage,
            editedMessage: options.editedMessage,
            editedScheduledMessage: options.editedScheduledMessage,
            didSaveScheduledMessage: options.didSaveScheduledMessage,
            willSendMessage: options.willSendMessage
        )
    }
    
    public func makeLeadingComposerView(
        options: LeadingComposerViewOptions
    ) -> some View {
        LeadingComposerView(
            factory: self,
            pickerTypeState: options.state,
            channelConfig: options.channelConfig,
            isCommandActive: options.isCommandActive
        )
    }
    
    @ViewBuilder
    public func makeComposerInputView(
        options: ComposerInputViewOptions
    ) -> some View {
        ComposerInputView(
            factory: self,
            channelController: options.channelController,
            text: options.text,
            selectedRangeLocation: options.selectedRangeLocation,
            command: options.command,
            recordingState: options.recordingState,
            recordingGestureLocation: options.recordingGestureLocation,
            composerAssets: options.composerAssets,
            addedCustomAttachments: options.addedCustomAttachments,
            addedVoiceRecordings: options.addedVoiceRecordings,
            quotedMessage: options.quotedMessage,
            editedMessage: options.editedMessage,
            maxMessageLength: options.maxMessageLength,
            cooldownDuration: options.cooldownDuration,
            hasContent: options.hasContent,
            canSendMessage: options.canSendMessage,
            audioRecordingInfo: options.audioRecordingInfo,
            pendingAudioRecordingURL: options.pendingAudioRecordingURL,
            onCustomAttachmentTap: options.onCustomAttachmentTap,
            removeAttachmentWithId: options.removeAttachmentWithId,
            sendMessage: options.sendMessage,
            onImagePasted: options.onImagePasted,
            startRecording: options.startRecording,
            stopRecording: options.stopRecording,
            confirmRecording: options.confirmRecording,
            discardRecording: options.discardRecording,
            previewRecording: options.previewRecording,
            showRecordingTip: options.showRecordingTip,
            sendInChannelShown: options.sendInChannelShown,
            showReplyInChannel: options.showReplyInChannel,
            onSendMessageLongPress: options.onSendMessageLongPress,
            editingScheduledMessage: options.editingScheduledMessage
        )
    }
    
    public func makeComposerTextInputView(
        options: ComposerTextInputViewOptions
    ) -> some View {
        ComposerTextInputView(
            text: options.text,
            height: options.height,
            selectedRangeLocation: options.selectedRangeLocation,
            placeholder: options.placeholder,
            editable: options.editable,
            maxMessageLength: options.maxMessageLength,
            currentHeight: options.currentHeight,
            onImagePasted: options.onImagePasted
        )
    }
    
    public func makeComposerInputTrailingView(
        options: ComposerInputTrailingViewOptions
    ) -> some View {
        TrailingInputComposerView(
            factory: self,
            text: options.$text,
            recordingState: options.$recordingState,
            composerCommand: options.$composerCommand,
            composerInputState: options.composerInputState,
            startRecording: options.startRecording,
            stopRecording: options.stopRecording,
            showRecordingTip: options.showRecordingTip,
            sendMessage: options.sendMessage,
            onSendMessageLongPress: options.onSendMessageLongPress
        )
    }
    
    public func makeTrailingComposerView(
        options: TrailingComposerViewOptions
    ) -> some View {
        EmptyView()
            .opacity(0)
            .hidden()
    }

    public func makeSendMessageButton(
        options: SendMessageButtonOptions
    ) -> some View {
        SendMessageButton(
            enabled: options.enabled,
            onTap: options.onTap,
            onLongPress: options.onLongPress
        )
    }

    public func makeConfirmEditButton(
        options: ConfirmEditButtonOptions
    ) -> some View {
        ConfirmEditButton(
            enabled: options.enabled,
            onTap: options.onTap,
            accessibilityLabel: options.accessibilityLabel
        )
    }
    
    public func makeScheduledMessageComposerActionsView(
        options: ScheduledMessageComposerActionsViewOptions
    ) -> some View {
        ScheduledMessageComposerActionsView(
            factory: self,
            actions: options.actions,
            usage: options.usage,
            onDismiss: options.onDismiss
        )
    }

    public func makeScheduledMessageCustomTimeView(
        options: ScheduledMessageCustomTimeViewOptions
    ) -> some View {
        ScheduledMessageCustomTimeView(
            factory: self,
            viewModel: ScheduledMessageCustomTimeViewModel(
                channelController: options.channelController,
                usage: options.usage,
                scheduledMessage: options.scheduledMessage,
                onSchedule: options.onSchedule
            ),
            preview: options.preview,
            onDismiss: options.onDismiss
        )
    }

    public func makeScheduledMessagesBannerView(
        options: ScheduledMessagesBannerViewOptions
    ) -> some View {
        ScheduledMessagesBannerView(
            viewModel: ScheduledMessagesBannerViewModel(
                channelScheduledMessages: .init(
                    scheduledMessages: options.scheduledMessages,
                    channelCount: options.channelCount,
                    channelLimit: options.channelLimit
                )
            ),
            onTap: options.onTap
        )
    }

    public func makeComposerVoiceRecordingInputView(
        options: ComposerVoiceRecordingInputViewOptions
    ) -> some View {
        ComposerVoiceRecordingInputView(
            factory: self,
            recordingState: options.recordingState,
            audioRecordingInfo: options.audioRecordingInfo,
            pendingAudioRecordingURL: options.pendingAudioRecordingURL,
            gestureLocation: options.gestureLocation,
            stopRecording: options.stopRecording,
            confirmRecording: options.confirmRecording,
            discardRecording: options.discardRecording,
            previewRecording: options.previewRecording
        )
    }
    
    public func makeAttachmentPickerView(
        options: AttachmentPickerViewOptions
    ) -> some View {
        AttachmentPickerView(
            viewFactory: self,
            selectedPickerState: options.attachmentPickerState,
            filePickerShown: options.filePickerShown,
            cameraPickerShown: options.cameraPickerShown,
            onFilesPicked: options.onFilesPicked,
            onPickerStateChange: options.onPickerStateChange,
            photoLibraryAssets: options.photoLibraryAssets,
            onAssetTap: options.onAssetTap,
            onCustomAttachmentTap: options.onCustomAttachmentTap,
            isAssetSelected: options.isAssetSelected,
            addedCustomAttachments: options.addedCustomAttachments,
            cameraImageAdded: options.cameraImageAdded,
            askForAssetsAccessPermissions: options.askForAssetsAccessPermissions,
            isDisplayed: options.isDisplayed,
            height: options.height,
            selectedAssetIds: options.selectedAssetIds,
            channelController: options.channelController,
            messageController: options.messageController,
            canSendPoll: options.canSendPoll,
            instantCommands: options.instantCommands,
            onCommandSelected: options.onCommandSelected
        )
    }

    public func makeAttachmentCommandsPickerView(
        options: AttachmentCommandsPickerViewOptions
    ) -> some View {
        AttachmentCommandsPickerView(
            instantCommands: options.instantCommands,
            onCommandSelected: options.onCommandSelected
        )
    }
    
    public func makeVoiceRecordingView(
        options: VoiceRecordingViewOptions
    ) -> some View {
        @Injected(\.utils) var utils
        return VoiceRecordingContainerView(
            factory: self,
            message: options.message,
            width: min(options.availableWidth, utils.messageListConfig.attachmentPreviewWidth),
            isFirst: options.isFirst,
            scrolledId: options.scrolledId,
            channel: options.channel
        )
    }

    public func makeVoiceRecordingTranscriptView(
        options: VoiceRecordingTranscriptViewOptions
    ) -> some View {
        VoiceRecordingTranscriptView(viewModel: VoiceRecordingTranscriptViewModel(options: options))
    }

    public func makeAudioAttachmentView(
        options: AudioAttachmentViewOptions
    ) -> some View {
        AudioAttachmentContainerView(factory: self, options: options)
    }
    
    public func makeCustomAttachmentPickerView(
        options: CustomAttachmentPickerViewOptions
    ) -> some View {
        EmptyView()
    }
    
    public func makeCustomAttachmentPreviewView(
        options: CustomAttachmentPreviewViewOptions
    ) -> some View {
        EmptyView()
    }
    
    public func makeAttachmentTypePickerView(
        options: AttachmentTypePickerViewOptions
    ) -> some View {
        AttachmentTypePickerView(
            selected: options.selected,
            canSendPoll: options.canSendPoll,
            onTap: options.onPickerStateChange
        )
    }
    
    public func makeAttachmentMediaPickerView(
        options: AttachmentMediaPickerViewOptions
    ) -> some View {
        AttachmentMediaPickerView(
            photoLibraryAssets: options.photoLibraryAssets,
            onImageTap: options.onAssetTap,
            imageSelected: options.isAssetSelected,
            selectedAssetIds: options.selectedAssetIds,
            isDisplayed: options.isDisplayed
        )
    }
    
    public func makeAttachmentFilePickerView(
        options: AttachmentFilePickerViewOptions
    ) -> some View {
        AttachmentFilePickerView(
            filePickerShown: options.filePickerShown,
            onFilesPicked: options.onFilesPicked
        )
    }
    
    public func makeAttachmentCameraPickerView(
        options: AttachmentCameraPickerViewOptions
    ) -> some View {
        AttachmentCameraPickerView(
            cameraPickerShown: options.cameraPickerShown,
            cameraImageAdded: options.cameraImageAdded
        )
    }

    public func makeAttachmentPollPickerView(options: AttachmentPollPickerViewOptions) -> some View {
        AttachmentPollPickerView(
            channelController: options.channelController,
            messageController: options.messageController
        )
    }
    
    public func makeSendInChannelView(
        options: SendInChannelViewOptions
    ) -> some View {
        SendInChannelView(
            sendInChannel: options.showReplyInChannel
        )
    }
    
    public func makeMessageActionsView(
        options: MessageActionsViewOptions
    ) -> some View {
        let messageActions = InjectedValues[\.utils].messageListConfig.supportedMessageActions(
            SupportedMessageActionsOptions(
                message: options.message,
                channel: options.channel,
                onFinish: options.onFinish,
                onError: options.onError
            )
        )
        
        return MessageActionsView(messageActions: messageActions)
    }
    
    public func makeBottomReactionsView(
        options: ReactionsBottomViewOptions
    ) -> some View {
        ReactionsContainer(
            message: options.message,
            topPlacement: false,
            onTapGesture: options.onTap,
            onLongPressGesture: options.onLongPress
        )
    }
    
    public func makeMessageReactionView(
        options: MessageReactionViewOptions
    ) -> some View {
        ReactionsContainer(
            message: options.message,
            topPlacement: true,
            onTapGesture: options.onTapGesture,
            onLongPressGesture: options.onLongPressGesture
        )
    }
    
    public func makeReactionsOverlayView(
        options: ReactionsOverlayViewOptions
    ) -> some View {
        ReactionsOverlayView(
            factory: self,
            channel: options.channel,
            currentSnapshot: options.currentSnapshot,
            messageDisplayInfo: options.messageDisplayInfo,
            onBackgroundTap: options.onBackgroundTap,
            onActionExecuted: options.onActionExecuted
        )
    }
    
    public func makeReactionsContentView(
        options: ReactionsContentViewOptions
    ) -> some View {
        ReactionsOverlayContainer(
            message: options.message,
            contentRect: options.contentRect,
            onReactionTap: options.onReactionTap,
            onMoreReactionsTap: options.onMoreReactionsTap
        )
    }
    
    public func makeMoreReactionsView(options: MoreReactionsViewOptions) -> some View {
        MoreReactionsView(onEmojiTap: options.onEmojiTap)
    }

    public func makeReactionsDetailView(options: ReactionsDetailViewOptions) -> some View {
        ReactionsDetailView(factory: self, message: options.message)
    }

    public func makeComposerQuotedMessageView(
        options: ComposerQuotedMessageViewOptions
    ) -> some View {
        ComposerQuotedMessageView(
            factory: self,
            quotedMessage: options.quotedMessage,
            onDismiss: options.onDismiss
        )
    }

    public func makeChatQuotedMessageView(
        options: ChatQuotedMessageViewOptions
    ) -> some View {
        ChatQuotedMessageView(
            factory: self,
            quotedMessage: options.quotedMessage,
            parentMessage: options.parentMessage,
            availableWidth: options.availableWidth,
            scrolledId: options.scrolledId
        )
    }

    public func makeQuotedMessageView(
        options: QuotedMessageViewOptions
    ) -> some View {
        QuotedMessageView(
            factory: self,
            viewModel: QuotedMessageViewModel(
                message: options.quotedMessage,
                currentUser: chatClient.currentUserController().currentUser,
                outgoing: options.outgoing
            ),
            padding: options.padding
        )
    }

    public func makeComposerEditedMessageView(
        options: ComposerEditedMessageViewOptions
    ) -> some View {
        EditedMessageView(
            factory: self,
            viewModel: EditedMessageViewModel(message: options.editedMessage, scheduled: options.scheduled),
            onDismiss: options.onDismiss
        )
    }

    public func makeMessageAttachmentPreviewThumbnailView(
        options: MessageAttachmentPreviewViewOptions
    ) -> some View {
        MessageAttachmentPreviewThumbnailView(thumbnail: options.thumbnail)
    }

    public func makeMessageAttachmentPreviewIconView(
        options: MessageAttachmentPreviewIconViewOptions
    ) -> some View {
        MessageAttachmentPreviewIconView(
            iconImage: InjectedValues[\.utils].messageAttachmentPreviewIconProvider.image(for: options.icon)
        )
    }
    
    public func makeSuggestionsContainerView(
        options: SuggestionsContainerViewOptions
    ) -> some View {
        SuggestionsContainerView(
            factory: self,
            suggestions: options.suggestions,
            handleCommand: options.handleCommand
        )
    }
    
    public func makeMessageReadIndicatorView(
        options: MessageReadIndicatorViewOptions
    ) -> some View {
        let readUsers = options.channel.readUsers(
            currentUserId: chatClient.currentUserId,
            message: options.message
        )
        let showDelivered = options.message.deliveryStatus(for: options.channel) == .delivered
        return MessageReadIndicatorView(
            readUsers: readUsers,
            showDelivered: showDelivered,
            localState: options.message.localState,
            usesInvertedStyle: options.usesInvertedStyle
        )
    }

    public func makeMessagePlayedReceiptView(
        options: MessagePlayedReceiptViewOptions
    ) -> some View {
        MessagePlayedReceiptView(
            playedCount: options.message.playedCount,
            isOneToOne: options.channel.isOneToOne,
            usesInvertedStyle: options.usesInvertedStyle
        )
    }
    
    public func makeNewMessagesDividerView(
        options: NewMessagesDividerViewOptions
    ) -> some View {
        NewMessagesDivider(
            newMessagesStartId: options.newMessagesStartId,
            count: options.count
        )
    }

    public func makeThreadRepliesDividerView(
        options: ThreadRepliesDividerViewOptions
    ) -> some View {
        ThreadRepliesDivider(
            replyCount: options.replyCount
        )
    }
    
    public func makeJumpToUnreadButtonOverlay(
        options: JumpToUnreadButtonOptions
    ) -> some ViewModifier {
        JumpToUnreadButtonOverlayModifier(
            isShown: options.isShown,
            unreadCount: options.channel.unreadCount.messages,
            onJumpToMessage: options.onJumpToMessage,
            onClose: options.onClose
        )
    }
    
    public func makePollView(options: PollViewOptions) -> some View {
        @Injected(\.utils) var utils
        return PollAttachmentView(
            factory: self,
            message: options.message,
            poll: options.poll,
            isFirst: options.isFirst,
            width: min(options.availableWidth, utils.messageListConfig.attachmentPreviewWidth),
            translationLanguage: options.translationLanguage
        )
    }

    // MARK: Threads

    public func makeThreadDestination(options: ThreadDestinationOptions) -> @MainActor (ChatThread) -> ChatChannelView<Self> {
        { [unowned self] thread in
            makeMessageThreadDestination(options: MessageThreadDestinationOptions())(thread.channel, thread.parentMessage)
        }
    }

    public func makeThreadListItem(
        options: ThreadListItemOptions<ThreadDestination>
    ) -> some View {
        let utils = InjectedValues[\.utils]
        return ChatThreadListNavigatableItem(
            thread: options.thread,
            threadListItem: ChatThreadListItem(
                viewModel: .init(thread: options.thread)
            ),
            threadDestination: options.threadDestination,
            selectedThread: options.selectedThread,
            handleTabBarVisibility: utils.messageListConfig.handleTabBarVisibility
        )
    }

    public func makeEmptyThreadsView(options: EmptyThreadsViewOptions) -> some View {
        EmptyThreadsView()
    }

    public func makeThreadListLoadingView(options: ThreadListLoadingViewOptions) -> some View {
        ChatThreadListLoadingView()
    }

    public func makeThreadListContainerViewModifier(options: ThreadListContainerModifierOptions) -> some ViewModifier {
        EmptyViewModifier()
    }

    public func makeThreadListHeaderViewModifier(options: ThreadListHeaderViewModifierOptions) -> some ViewModifier {
        ChatThreadListHeaderViewModifier(title: options.title)
    }

    public func makeThreadListHeaderView(options: ThreadListHeaderViewOptions) -> some View {
        ChatThreadListHeaderView(viewModel: options.viewModel)
    }

    public func makeThreadListFooterView(options: ThreadListFooterViewOptions) -> some View {
        ChatThreadListFooterView(viewModel: options.viewModel)
    }

    public func makeThreadListBackground(options: ThreadListBackgroundOptions) -> some View {
        Color(options.colors.backgroundCoreElevation0)
            .edgesIgnoringSafeArea(.bottom)
    }

    public func makeThreadListItemBackground(
        options: ThreadListItemBackgroundOptions
    ) -> some View {
        let colors = InjectedValues[\.colors]
        return Color(colors.backgroundCoreElevation0)
    }

    public func makeThreadListDividerItem(options: ThreadListDividerItemOptions) -> some View {
        Divider()
    }
    
    public func makeMemberAddView(
        options: MemberAddViewOptions
    ) -> some View {
        MemberAddView(loadedUserIds: options.options.loadedUserIds, onConfirm: options.onConfirm)
    }

    public func makeChannelInfoActionsView(
        options: ChannelInfoActionsViewOptions
    ) -> some View {
        ChannelInfoActionsView(options: options)
    }

    public func makeAttachmentTextView(
        options: AttachmentTextViewOptions
    ) -> some View {
        AttachmentTextView(
            factory: self,
            message: options.message,
            availableWidth: options.availableWidth,
            translationLanguage: options.translationLanguage
        )
    }

    public func makeStreamTextView(
        options: StreamTextViewOptions
    ) -> some View {
        StreamTextView(
            message: options.message,
            translationLanguage: options.translationLanguage
        )
    }

    // MARK: Scheduled Messages

    public func makeScheduledMessageChannelAvatarView(options: ScheduledMessageChannelAvatarViewOptions) -> some View {
        let channel = options.channel
        // The current user is last, like in the avatar of a channel.
        let members = channel.members.filter { $0.id != chatClient.currentUserId }
            + channel.members.filter { $0.id == chatClient.currentUserId }
        return ChannelAvatar(
            url: channel.imageURL,
            size: options.size,
            stackedPlaceholders: members.map { ($0.imageURL, UserAvatar.initials(from: $0.name ?? "")) },
            memberCount: channel.memberCount,
            directMessageChannel: channel.isDirectMessageChannel
        )
    }

    public func makeScheduledMessageListView(options: ScheduledMessageListViewOptions) -> some View {
        ScheduledMessageListView(
            viewFactory: self,
            viewModel: options.channelController.cid.map { cid in
                ViewModelsFactory.makeScheduledMessageListViewModel(
                    scheduledMessageListController: options.channelController.client.scheduledMessageListController(
                        query: .init(filter: .equal(.cid, to: cid))
                    ),
                    parentMessageId: options.parentMessageId
                )
            },
            title: options.title,
            embedInNavigationView: false
        )
    }

    public func makeScheduledMessageListActionsView(options: ScheduledMessageListActionsViewOptions) -> some View {
        ScheduledMessageListActionsView(factory: self, actions: options.actions)
    }

    public func makeEmptyScheduledMessagesView(options: EmptyScheduledMessagesViewOptions) -> some View {
        EmptyContentView(
            image: InjectedValues[\.images].noScheduledMessages,
            title: L10n.ScheduledMessages.NoContent.title,
            description: L10n.ScheduledMessages.NoContent.message
        )
        .accessibilityIdentifier("EmptyScheduledMessagesView")
    }

    public func makeScheduledMessageListDividerItem(options: ScheduledMessageListDividerItemOptions) -> some View {
        Divider()
            .overlay(Color(InjectedValues[\.colors].borderCoreSubtle))
    }

    public func makeScheduledMessageListErrorView(options: ScheduledMessageListErrorViewOptions) -> some View {
        EmptyContentView(
            image: InjectedValues[\.images].scheduledMessagesLoadError,
            description: L10n.ScheduledMessages.Error.message,
            action: .init(title: L10n.ScheduledMessages.Error.retry, action: options.onRetry)
        )
        .accessibilityIdentifier("ScheduledMessageListErrorView")
    }

    public func makeScheduledMessageListHeaderViewModifier(
        options: ScheduledMessageListHeaderViewModifierOptions
    ) -> some ViewModifier {
        ChatThreadListHeaderViewModifier(title: options.title)
    }

    public func makeScheduledMessageListItem(options: ScheduledMessageListItemOptions) -> some View {
        ScheduledMessageListItem(viewFactory: self, scheduledMessage: options.scheduledMessage, failureText: options.failureText)
    }

    public func makeScheduledMessageListLoadingView(options: ScheduledMessageListLoadingViewOptions) -> some View {
        ScheduledMessageListLoadingView()
    }

    // MARK: - Unified Search

    public func makeUnifiedSearchUserItem(options: UnifiedSearchUserItemOptions) -> some View {
        UnifiedSearchUserItem(factory: self, user: options.user, handle: options.handle)
    }

    public func makeUnifiedSearchChannelItem(options: UnifiedSearchChannelItemOptions) -> some View {
        UnifiedSearchChannelItem(factory: self, channel: options.channel, channelName: options.channelName)
    }

    public func makeUnifiedSearchMessageItem(options: UnifiedSearchMessageItemOptions) -> some View {
        UnifiedSearchMessageItem(
            factory: self,
            messageResult: options.messageResult,
            query: options.query,
            channelName: options.channelName
        )
    }

    public func makeUnifiedSearchSectionHeader(options: UnifiedSearchSectionHeaderOptions) -> some View {
        UnifiedSearchSectionHeader(entity: options.entity, title: options.title, onSeeAll: options.onSeeAll)
    }

    public func makeUnifiedSearchTopSectionsView(options: UnifiedSearchCustomSectionsViewOptions) -> some View {
        EmptyView()
    }

    public func makeUnifiedSearchBottomSectionsView(options: UnifiedSearchCustomSectionsViewOptions) -> some View {
        EmptyView()
    }

    public func makeUnifiedSearchEmptyQueryView(options: UnifiedSearchEmptyQueryViewOptions) -> some View {
        EmptyContentView(
            image: InjectedValues[\.images].noContent,
            description: L10n.UnifiedSearch.Empty.message,
            descriptionMaxWidth: UnifiedSearchMetrics.emptyStateDescriptionWidth
        )
        .accessibilityIdentifier("UnifiedSearchEmptyQueryView")
    }

    public func makeUnifiedSearchLoadingView(options: UnifiedSearchLoadingViewOptions) -> some View {
        UnifiedSearchLoadingView(
            factory: self,
            sections: options.sections,
            titles: options.titles,
            itemsCount: options.itemsCount
        )
    }

    public func makeUnifiedSearchLoadingItem(options: UnifiedSearchLoadingItemOptions) -> some View {
        UnifiedSearchSkeletonRow(section: options.entity)
    }

    public func makeUnifiedSearchSeeAllTitleView(options: UnifiedSearchSeeAllTitleViewOptions) -> some View {
        UnifiedSearchSeeAllTitleView(title: options.title, query: options.query)
    }

    public func makeUnifiedSearchLoadMoreErrorView(options: UnifiedSearchLoadMoreErrorViewOptions) -> some View {
        UnifiedSearchLoadMoreErrorView(onRetry: options.onRetry)
    }

    public func makeUnifiedSearchOpeningView(options: UnifiedSearchOpeningViewOptions) -> some View {
        UnifiedSearchOpeningSnackBar(options: options)
    }

    public func makeUnifiedSearchNoResultsView(options: UnifiedSearchNoResultsViewOptions) -> some View {
        EmptyContentView(
            image: InjectedValues[\.images].noContent,
            title: L10n.UnifiedSearch.NoResults.title(options.query),
            description: L10n.UnifiedSearch.NoResults.message,
            descriptionMaxWidth: UnifiedSearchMetrics.emptyStateDescriptionWidth
        )
        .accessibilityIdentifier("UnifiedSearchNoResultsView")
    }

    public func makeChannelListUnifiedSearchView(options: ChannelListUnifiedSearchViewOptions) -> some View {
        UnifiedSearchResultsView(
            factory: self,
            searchText: options.searchText,
            onChannelSelected: options.onChannelSelected,
            onUserSelected: options.onUserSelected,
            onChannelWillBePushed: options.onChannelWillBePushed,
            onPushedViewChange: options.onPushedViewChange
        )
    }

    public func makeUnifiedSearchErrorView(options: UnifiedSearchErrorViewOptions) -> some View {
        EmptyContentView(
            image: InjectedValues[\.images].noContent,
            title: L10n.UnifiedSearch.Error.title,
            description: L10n.UnifiedSearch.Error.message,
            action: .init(title: L10n.UnifiedSearch.Error.retry, action: options.onRetry),
            descriptionMaxWidth: UnifiedSearchMetrics.emptyStateDescriptionWidth
        )
        .accessibilityIdentifier("UnifiedSearchErrorView")
    }

    public func makeUnifiedSearchLimitNoticeView(options: UnifiedSearchLimitNoticeViewOptions) -> some View {
        UnifiedSearchLimitNoticeView(maximumTextLength: options.maximumTextLength)
    }

    public func makeUnifiedSearchSectionListView(options: UnifiedSearchSectionListViewOptions) -> some View {
        UnifiedSearchSectionListView(
            factory: self,
            viewModel: options.viewModel,
            section: options.entity,
            navigation: UnifiedSearchNavigationHandlers(
                onChannelSelected: options.onChannelSelected,
                onUserSelected: options.onUserSelected,
                onWillPushChannel: options.onChannelWillBePushed
            )
        )
    }

    public func makeUnifiedSearchChannelDestination(options: UnifiedSearchChannelDestinationOptions) -> some View {
        makeChannelDestination(options: ChannelDestinationOptions(isInSplitView: options.isInSplitView))(
            ChannelSelectionInfo(channel: options.channel, message: nil, searchType: .channels)
        )
    }

    public func makeUnifiedSearchMessageDestination(options: UnifiedSearchMessageDestinationOptions) -> some View {
        makeChannelDestination(options: ChannelDestinationOptions(isInSplitView: options.isInSplitView))(
            ChannelSelectionInfo(channel: options.channel, message: options.message, searchType: .messages)
        )
    }

    public func makeUnifiedSearchSectionErrorView(options: UnifiedSearchSectionErrorViewOptions) -> some View {
        UnifiedSearchSectionErrorView(
            title: options.title,
            message: options.message,
            retryAccessibilityIdentifier: "UnifiedSearchSectionRetryButton-\(options.entity.rawValue)",
            onRetry: options.onRetry
        )
    }

    public func makeUnifiedSearchUserDestination(options: UnifiedSearchUserDestinationOptions) -> some View {
        UnifiedSearchUserDestinationView(
            factory: self,
            user: options.user,
            channelController: options.channelController,
            isInSplitView: options.isInSplitView
        )
    }

    // MARK: - Deprecated

    @available(*, deprecated, message: "Override `makeMediaViewer(options:)` for a custom full-screen video player, or `makeMediaViewerToolbarModifier`/`makeMediaViewerFooterView` to customize just the toolbar/bottom bar. Will be removed in a future major release.")
    public func makeVideoPlayerHeaderView(
        options: VideoPlayerHeaderViewOptions
    ) -> some View {
        EmptyView()
    }

    @available(*, deprecated, message: "Override `makeMediaViewer(options:)` for a custom full-screen video player, or `makeMediaViewerToolbarModifier`/`makeMediaViewerFooterView` to customize just the toolbar/bottom bar. Will be removed in a future major release.")
    public func makeVideoPlayerFooterView(
        options: VideoPlayerFooterViewOptions
    ) -> some View {
        EmptyView()
    }
}

/// Default class conforming to `ViewFactory`, used throughout the SDK.
public class DefaultViewFactory: ViewFactory {
    @Injected(\.chatClient) public var chatClient
    
    public var styles = RegularStyles()
        
    private init() {
        // Private init.
    }
    
    public static let shared = DefaultViewFactory()
}
