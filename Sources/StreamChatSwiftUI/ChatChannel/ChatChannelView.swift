//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// View for the chat channel.
public struct ChatChannelView<Factory: ViewFactory>: View, KeyboardReadable {
    @Injected(\.colors) private var colors
    @Injected(\.utils) private var utils
    @Injected(\.tokens) private var tokens
    @Injected(\.chatClient) private var chatClient

    @StateObject private var viewModel: ChatChannelViewModel

    @Environment(\.presentationMode) var presentationMode

    @State private var messageDisplayInfo: MessageDisplayInfo?
    @State private var keyboardShown = false
    @State private var tabBarAvailable: Bool = false
    @State private var floatingComposerHeight: CGFloat
    @State private var composerBannerHeight: CGFloat = 0
    
    private var factory: Factory
    let isInSplitView: Bool
    let isMessageThread: Bool
    let opensSentInChannel: Bool

    public init(
        viewFactory: Factory = DefaultViewFactory.shared,
        viewModel: ChatChannelViewModel? = nil,
        channelController: ChatChannelController,
        messageController: ChatMessageController? = nil,
        scrollToMessage: ChatMessage? = nil,
        composerPlacement: ComposerPlacement = .floating,
        isInSplitView: Bool = false
    ) {
        self.init(
            viewFactory: viewFactory,
            viewModel: viewModel,
            channelController: channelController,
            messageController: messageController,
            scrollToMessage: scrollToMessage,
            composerPlacement: composerPlacement,
            isInSplitView: isInSplitView,
            skipsThreadNavigation: false,
            opensSentInChannel: false
        )
    }

    init(
        viewFactory: Factory = DefaultViewFactory.shared,
        viewModel: ChatChannelViewModel? = nil,
        channelController: ChatChannelController,
        messageController: ChatMessageController? = nil,
        scrollToMessage: ChatMessage? = nil,
        composerPlacement: ComposerPlacement = .floating,
        isInSplitView: Bool = false,
        skipsThreadNavigation: Bool = false,
        opensSentInChannel: Bool = false,
        uncreatedChannelMembers: [ChatUser] = []
    ) {
        _floatingComposerHeight = State(initialValue: Self.defaultFloatingComposerHeight())
        _viewModel = StateObject(
            wrappedValue: viewModel ?? ViewModelsFactory.makeChannelViewModel(
                with: channelController,
                messageController: messageController,
                scrollToMessage: scrollToMessage,
                skipsInitialThreadNavigation: skipsThreadNavigation,
                uncreatedChannelMembers: uncreatedChannelMembers
            )
        )
        factory = viewFactory
        self.isInSplitView = isInSplitView
        isMessageThread = viewModel?.isMessageThread ?? (messageController != nil)
        self.opensSentInChannel = opensSentInChannel
    }

    public var body: some View {
        ZStack {
            // Keep the channel content mounted across the brief window after `isChannelCreated`
            // becomes `true` and before the saved `ChatChannel` reaches `viewModel.channel`,
            // so SwiftUI does not tear down `MessageComposerView`.
            if viewModel.channel != nil || viewModel.channelController.createsChannelOnFirstMessage {
                VStack(spacing: 0) {
                    if let channel = viewModel.channel, !viewModel.messages.isEmpty {
                        MessageListView(
                            factory: factory,
                            channel: channel,
                            messages: viewModel.messages,
                            messagesGroupingInfo: viewModel.messagesGroupingInfo,
                            scrolledId: $viewModel.scrolledId,
                            showScrollToLatestButton: $viewModel.showScrollToLatestButton,
                            quotedMessage: $viewModel.quotedMessage,
                            currentDateString: viewModel.currentDateString,
                            listId: viewModel.listId,
                            isMessageThread: isMessageThread,
                            shouldShowTypingIndicator: viewModel.shouldShowInlineTypingIndicator,
                            bottomInset: messageListBottomInset,
                            scrollPosition: $viewModel.scrollPosition,
                            loadingNextMessages: viewModel.loadingNextMessages,
                            firstUnreadMessageId: $viewModel.firstUnreadMessageId,
                            canMarkRead: viewModel.canMarkReadInMessageList,
                            onMessageAppear: viewModel.handleMessageAppear(index:scrollDirection:),
                            onScrollToBottom: viewModel.scrollToLastMessage,
                            onLongPress: { displayInfo in
                                let isBouncedAlertEnabled = utils.messageListConfig.bouncedMessagesAlertActionsEnabled
                                if isBouncedAlertEnabled && displayInfo.message.isBounced {
                                    viewModel.showBouncedActionsView(for: displayInfo.message)
                                } else if displayInfo.showsMessageActions {
                                    messageDisplayInfo = displayInfo
                                    withAnimation {
                                        viewModel.showReactionOverlay(for: AnyView(self))
                                    }
                                } else {
                                    viewModel.reactionsDetailMessage = displayInfo.message
                                }
                            },
                            onJumpToMessage: viewModel.jumpToMessage(messageId:)
                        )
                        .onAppear(perform: viewModel.onMessageListAppear)
                        .edgesIgnoringSafeArea(.bottom)
                        .environment(\.highlightedMessageId, viewModel.highlightedMessageId)
                        .dismissKeyboardOnTap(enabled: true) {
                            hideComposerCommandsAndAttachmentsPicker()
                        }
                        .overlay(
                            viewModel.currentDateString != nil ?
                                VStack {
                                    factory.makeDateIndicatorView(options: DateIndicatorViewOptions(dateString: viewModel.currentDateString!))
                                    Spacer()
                                }
                                : nil
                        )
                    } else if let channel = viewModel.channel {
                        ZStack(alignment: emptyChannelTypingIndicatorAlignment) {
                            factory.makeEmptyMessagesView(options: EmptyMessagesViewOptions(channel: channel))
                                // Keeps the empty view filling (and centered in) the
                                // available space, independent of the alignment the
                                // typing indicator needs.
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .dismissKeyboardOnTap(enabled: keyboardShown) {
                                    hideComposerCommandsAndAttachmentsPicker()
                                }
                            if viewModel.shouldShowInlineTypingIndicator {
                                factory.makeInlineTypingIndicatorView(
                                    options: TypingIndicatorViewOptions(
                                        channel: channel,
                                        currentUserId: chatClient.currentUserId
                                    )
                                )
                                .padding(.top, messagesStartAtTheTop ? tokens.spacingSm : 0)
                                .padding(.bottom, messagesStartAtTheTop ? 0 : emptyChannelTypingIndicatorBottomPadding)
                            }
                        }
                    } else {
                        Color(colors.backgroundCoreApp)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .accessibilityIdentifier("EmptyMessagesView")
                            .dismissKeyboardOnTap(enabled: keyboardShown) {
                                hideComposerCommandsAndAttachmentsPicker()
                            }
                    }

                    Divider()
                        .opacity(0)
                        .navigationBarBackButtonHidden(viewModel.reactionsShown)
                        .modifier(
                            factory.makeChannelBarsVisibilityViewModifier(
                                options: ChannelBarsVisibilityViewModifierOptions(shouldShow: !viewModel.reactionsShown)
                            )
                        )
                        .modifier(channelHeaderModifier)
                        .animation(nil)

                    if composerPlacement == .docked {
                        composerView
                            .opacity((
                                utils.messageListConfig.messagePopoverEnabled && messageDisplayInfo != nil && !viewModel
                                    .reactionsShown && viewModel.channel?.isFrozen == false
                            ) ? 0 : 1)
                    }

                    if let channel = viewModel.channel {
                        if !isMessageThread {
                            NavigationLink(
                                isActive: $viewModel.threadMessageShown
                            ) {
                                if let message = viewModel.threadMessage {
                                    let threadDestination = factory.makeMessageThreadDestination(options: MessageThreadDestinationOptions())
                                    threadDestination(channel, message)
                                } else {
                                    EmptyView()
                                }
                            } label: {
                                EmptyView()
                            }
                            .opacity(0) // Fixes showing accessibility button shape
                        } else if opensSentInChannel {
                            NavigationLink(
                                isActive: $viewModel.sentInChannelShown
                            ) {
                                if let selectionInfo = viewModel.sentInChannelSelection {
                                    LazyView(
                                        factory.makeChannelDestination(
                                            options: ChannelDestinationOptions(isInSplitView: isInSplitView)
                                        )(selectionInfo)
                                    )
                                } else {
                                    EmptyView()
                                }
                            } label: {
                                EmptyView()
                            }
                            .isDetailLink(!isInSplitView)
                            .opacity(0) // Fixes showing accessibility button shape
                            .accessibilityHidden(true)
                        }
                    }
                }
                // While the reactions overlay is shown it acts as a modal: hide the
                // chat content behind it so VoiceOver only exposes the overlay's
                // reactions and message actions. Applied before `.overlay` so the
                // overlay itself stays accessible.
                .accessibilityHidden(viewModel.reactionsShown)
                .overlay(
                    viewModel.channel != nil && viewModel.currentSnapshot != nil && messageDisplayInfo != nil && viewModel.reactionsShown ?
                        factory.makeReactionsOverlayView(
                            options: ReactionsOverlayViewOptions(
                                channel: viewModel.channel!,
                                currentSnapshot: viewModel.currentSnapshot!,
                                messageDisplayInfo: messageDisplayInfo!,
                                onBackgroundTap: {
                                    viewModel.reactionsShown = false
                                    if messageDisplayInfo?.keyboardWasShown == true {
                                        becomeFirstResponder()
                                    }
                                    messageDisplayInfo = nil
                                }, onActionExecuted: { actionInfo in
                                    viewModel.messageActionExecuted(actionInfo)
                                    messageDisplayInfo = nil
                                }
                            )
                        )
                        .transition(.identity)
                        .edgesIgnoringSafeArea(.all)
                        : nil
                )
                .modifier(FloatingComposerContainer(
                    composerPlacement: composerPlacement,
                    composer: {
                        composerView
                            .padding(.bottom, floatingComposerBottomPadding)
                            .opacity(viewModel.reactionsShown ? 0 : 1)
                            .accessibilityHidden(viewModel.reactionsShown)
                    }
                ))
            } else if viewModel.channelLoadingFailed {
                factory.makeChannelErrorView(
                    options: ChannelErrorViewOptions(onRetry: viewModel.synchronizeChannel)
                )
            } else {
                factory.makeChannelLoadingView(options: ChannelLoadingViewOptions())
            }
        }
        .onPreferenceChange(FloatingComposerHeightPreferenceKey.self) { value in
            guard composerPlacement == .floating, value > 0 else { return }
            floatingComposerHeight = value + bottomPadding
        }
        .onPreferenceChange(ComposerBannerHeightPreferenceKey.self) { value in
            composerBannerHeight = value
        }
        .navigationBarTitleDisplayMode(utils.messageListConfig.navigationBarDisplayMode)
        .onReceive(keyboardWillChangePublisher, perform: { visible in
            keyboardShown = visible
        })
        .onReceive(NotificationCenter.default.publisher(
            for: NSNotification.Name(dismissChannel)
        ), perform: { _ in
            presentationMode.wrappedValue.dismiss()
        })
        .onReceive(
            NotificationCenter.default.publisher(
                for: MessageRepliesConstants.channelMessageNavigationNotification
            )
        ) { notification in
            guard opensSentInChannel else { return }
            viewModel.openSentInChannel(from: notification)
        }
        .onAppear {
            viewModel.onViewAppear()
            if utils.messageListConfig.becomesFirstResponderOnOpen {
                keyboardShown = true
            }
        }
        .onDisappear {
            viewModel.onViewDissappear()
            viewModel.reactionsShown = false
            messageDisplayInfo = nil
        }
        .background(
            Color(factory.styles.composerPlacement == .docked ? colors.backgroundCoreElevation1 : .clear)
                .background(
                    TabBarAccessor { _ in
                        tabBarAvailable = utils.messageListConfig.handleTabBarVisibility
                    }
                )
                .ignoresSafeArea(.all)
                .allowsHitTesting(false)
        )
        .padding(.bottom, contentBottomPadding)
        .ignoresSafeArea(.container, edges: ignoresBottomSafeArea ? .bottom : [])
        .alertBanner(isPresented: $viewModel.showAlertBanner)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ChatChannelView")
        .modifier(factory.styles.makeBouncedMessageActionsModifier(viewModel: viewModel))
        .accentColor(Color(colors.accentPrimary))
        .sheet(item: $viewModel.reactionsDetailMessage) { message in
            factory.makeReactionsDetailView(
                options: ReactionsDetailViewOptions(message: message)
            )
            .modifier(PresentationDetentsModifier(sheetSizes: [.medium, .large]))
        }
    }
    
    private var channelHeaderModifier: ChannelHeaderContainerModifier<Factory> {
        let avatarInfo = viewModel.uncreatedChannelAvatarInfo
        return ChannelHeaderContainerModifier(
            factory: factory,
            channel: viewModel.channel,
            headerType: viewModel.channelHeaderType,
            shouldShowTypingIndicator: viewModel.shouldShowNavigationBarTypingIndicator,
            uncreatedHeader: UncreatedChannelHeaderModifier(
                title: viewModel.uncreatedChannelTitle,
                subtitle: viewModel.uncreatedChannelSubtitle,
                avatarURL: avatarInfo.url,
                stackedPlaceholders: avatarInfo.stackedPlaceholders,
                memberCount: avatarInfo.memberCount,
                isDirectMessage: avatarInfo.isDirectMessage,
                indicator: avatarInfo.indicator
            )
        )
    }

    private var composerView: some View {
        factory.makeMessageComposerViewType(
            options: MessageComposerViewTypeOptions(
                channelController: viewModel.channelController,
                messageController: viewModel.messageController,
                quotedMessage: $viewModel.quotedMessage,
                editedMessage: $viewModel.editedMessage,
                willSendMessage: {
                    viewModel.messageSentTapped()
                }
            )
        )
    }
    
    private var composerPlacement: ComposerPlacement {
        factory.styles.composerPlacement
    }

    private var messagesStartAtTheTop: Bool {
        utils.messageListConfig.shouldMessagesStartAtTheTop
    }

    /// Where the inline typing indicator sits while the channel has no messages.
    /// It follows the message list's reading direction, so it appears where the
    /// first incoming message would: at the top when messages start at the top,
    /// right above the composer otherwise.
    private var emptyChannelTypingIndicatorAlignment: Alignment {
        messagesStartAtTheTop ? .top : .bottom
    }

    /// Space the inline typing indicator has to clear in an empty channel to stay
    /// above the floating composer. Unlike the message list, the empty state does
    /// not ignore the bottom safe area, so only the composer's own height counts.
    private var emptyChannelTypingIndicatorBottomPadding: CGFloat {
        guard composerPlacement == .floating else { return composerBannerHeight }
        return floatingComposerBottomPadding + max(0, floatingComposerHeight - bottomPadding) + composerBannerHeight
    }

    private var messageListBottomInset: CGFloat {
        let composerInset = composerPlacement == .floating ? floatingComposerHeight - (keyboardShown ? bottomPadding : 0) : 0
        return composerInset + composerBannerHeight
    }

    private var generatingSnapshot: Bool {
        if #available(iOS 26, *) {
            false
        } else {
            tabBarAvailable && messageDisplayInfo != nil && !viewModel.reactionsShown
        }
    }

    private var bottomPadding: CGFloat {
        guard !isInSplitView else { return 0 }
        return topVC()?.view.safeAreaInsets.bottom ?? 0
    }

    private var ignoresBottomSafeArea: Bool {
        tabBarAvailable && !isInSplitView
    }

    /// Whether bottom safe-area compensation is needed.
    /// When the tab bar is visible the bottom safe area is ignored,
    /// so we must add padding manually — unless the keyboard already provides it.
    private var needsBottomSafeAreaPadding: Bool {
        !keyboardShown && ignoresBottomSafeArea
    }

    /// Whether the floating composer should own the bottom safe-area padding
    /// instead of the main content. This happens in threads and during
    /// pre-iOS 26 snapshot generation, where the content skips its own padding.
    private var floatingComposerOwnsBottomPadding: Bool {
        composerPlacement == .floating && (isMessageThread || generatingSnapshot)
    }

    /// Bottom padding for the main content area.
    private var contentBottomPadding: CGFloat {
        guard needsBottomSafeAreaPadding, !generatingSnapshot else { return 0 }
        return floatingComposerOwnsBottomPadding ? 0 : bottomPadding
    }

    /// Bottom padding for the floating composer overlay.
    /// In threads and during snapshot generation, the main content skips
    /// its bottom padding, so the floating composer compensates.
    private var floatingComposerBottomPadding: CGFloat {
        guard needsBottomSafeAreaPadding, floatingComposerOwnsBottomPadding else { return 0 }
        return bottomPadding
    }

    private func hideComposerCommandsAndAttachmentsPicker() {
        NotificationCenter.default.post(
            name: .attachmentPickerHiddenNotification, object: nil
        )
        NotificationCenter.default.post(
            name: .commandsOverlayHiddenNotification, object: nil
        )
    }
}

public enum ComposerPlacement {
    case docked
    case floating
}

private extension ChatChannelView {
    static func defaultFloatingComposerHeight() -> CGFloat {
        let utils = InjectedValues[\.utils]
        let baseHeight = utils.composerConfig.inputViewMinHeight
        let spacing: CGFloat = 60
        return baseHeight + spacing
    }
}

private struct FloatingComposerContainer<Composer: View>: ViewModifier {
    let composerPlacement: ComposerPlacement
    let composer: () -> Composer

    func body(content: Content) -> some View {
        if composerPlacement == .docked {
            content
        } else {
            if #available(iOS 15.0, *) {
                content
                    .overlay(alignment: .bottom) {
                        composer()
                    }
            } else {
                content
                    .overlay(
                        composer()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    )
            }
        }
    }
}

private struct ChannelHeaderContainerModifier<Factory: ViewFactory>: ViewModifier {
    let factory: Factory
    let channel: ChatChannel?
    let headerType: ChannelHeaderType
    let shouldShowTypingIndicator: Bool
    let uncreatedHeader: UncreatedChannelHeaderModifier

    func body(content: Content) -> some View {
        if headerType == .messageThread {
            content
                .modifier(factory.makeMessageThreadHeaderViewModifier(options: MessageThreadHeaderViewModifierOptions()))
        } else if let channel {
            content
                .modifier(
                    factory.makeChannelHeaderViewModifier(
                        options: ChannelHeaderViewModifierOptions(
                            channel: channel,
                            shouldShowTypingIndicator: shouldShowTypingIndicator
                        )
                    )
                )
        } else {
            content
                .modifier(uncreatedHeader)
        }
    }
}
