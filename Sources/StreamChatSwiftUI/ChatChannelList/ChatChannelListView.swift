//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// View for the chat channel list.
public struct ChatChannelListView<Factory: ViewFactory>: View {
    @Injected(\.fonts) private var fonts
    @Injected(\.colors) private var colors
    @Injected(\.utils) private var utils

    @StateObject private var viewModel: ChatChannelListViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let viewFactory: Factory
    private let title: String
    private let customOnItemTap: (@MainActor (ChatChannel) -> Void)?
    private var embedInNavigationView: Bool
    private var handleTabBarVisibility: Bool

    /// Creates a channel list view.
    ///
    /// - Parameters:
    ///   - viewFactory: The view factory used for creating views used by the channel list.
    ///   - viewModel: The view model instance providing the data. Default view model is created if nil.
    ///   - channelListController: The channel list controller managing the list of channels used as a data souce for the view model. Default controller is created if nil.
    ///   - title: A title used as the navigation bar title.
    ///   - onItemTap: A closure for handling a tap on the channel item. Default closure updates the ``ChatChannelListViewModel/selectedChannel`` property in the view model.
    ///   - selectedChannelId: The id of a channel to be opened after the initial channel list load.
    ///   - handleTabBarVisibility: True, if TabBar visibility should be automatically updated.
    ///   - embedInNavigationView: True, if the channel list view should be embedded in a navigation stack.
    ///   - searchType: The type of data the channel list should perform a search. By default it searches messages.
    ///
    /// Changing the instance of the passed in `viewModel` or `channelListController` does not have an effect without reloading the channel list view by assigning a custom identity. The custom identity should be refreshed when either of the passed in instances have been recreated.
    /// ```swift
    /// ChatChannelListView(
    ///   viewModel: viewModel
    /// )
    /// .id(myCustomViewIdentity)
    /// ```
    public init(
        viewFactory: Factory = DefaultViewFactory.shared,
        viewModel: ChatChannelListViewModel? = nil,
        channelListController: ChatChannelListController? = nil,
        title: String = "Stream Chat",
        onItemTap: (@MainActor (ChatChannel) -> Void)? = nil,
        selectedChannelId: String? = nil,
        handleTabBarVisibility: Bool = true,
        embedInNavigationView: Bool = true,
        searchType: ChannelListSearchType = .messages
    ) {
        _viewModel = StateObject(
            wrappedValue: viewModel ?? ViewModelsFactory.makeChannelListViewModel(
                channelListController: channelListController,
                selectedChannelId: selectedChannelId,
                searchType: searchType
            )
        )
        self.viewFactory = viewFactory
        self.title = title
        self.handleTabBarVisibility = handleTabBarVisibility
        self.embedInNavigationView = embedInNavigationView
        customOnItemTap = onItemTap
    }
    
    var onItemTap: @MainActor (ChatChannel) -> Void {
        if let customOnItemTap {
            return customOnItemTap
        }
        return { [weak viewModel] channel in
            viewModel?.selectedChannel = channel.channelSelectionInfo
        }
    }

    public var body: some View {
        containerView
            .sheet(isPresented: $viewModel.channelPopupShown, content: {
                channelPopup()
            })
            .if(!usesAdaptiveSplitView, transform: { view in
                view.navigationViewStyle(.stack)
            })
            .onAppear {
                viewModel.setSplitViewActive(usesAdaptiveSplitView)
            }
            .onChange(of: usesAdaptiveSplitView) { isActive in
                viewModel.setSplitViewActive(isActive)
            }
            .accessibilityIdentifier("ChatChannelListView")
    }

    @ViewBuilder
    private var containerView: some View {
        if usesAdaptiveSplitView {
            if #available(iOS 16, *) {
                NavigationSplitView {
                    content
                } detail: {
                    splitViewDetail()
                }
                .accentColor(Color(colors.navigationBarTintColor))
                .environment(\.splitViewSelectedChannelId, viewModel.selectedChannel?.id)
            }
        } else {
            NavigationContainerView(embedInNavigationView: embedInNavigationView) {
                content
            }
        }
    }

    private var content: some View {
        Group {
            if viewModel.loading {
                viewFactory.makeLoadingView(options: LoadingViewOptions())
            } else if viewModel.channels.isEmpty {
                viewFactory.makeEmptyChannelsView(options: EmptyChannelsViewOptions())
            } else {
                ChatChannelListContentView(
                    viewFactory: viewFactory,
                    viewModel: viewModel,
                    channelDestination: usesAdaptiveSplitView ? nil : channelDestination,
                    onItemTap: onItemTap
                )
            }
        }
        .onDisappear(perform: {
            if viewModel.selectedChannel != nil {
                viewModel.hideTabBar = true
            }
            if viewModel.swipedChannelId != nil {
                viewModel.swipedChannelId = nil
            }
        })
        .background(
            viewFactory.makeChannelListBackground(options: .init())
        )
        .background(
            !usesAdaptiveSplitView && handleTabBarVisibility ?
                Color.clear.background(
                    TabBarAccessor(isTabBarHidden: viewModel.hideTabBar)
                )
                .allowsHitTesting(false)
                : nil
        )
        .alert(isPresented: $viewModel.alertShown) {
            switch viewModel.channelAlertType {
            case let .deleteChannel(channel):
                Alert(
                    title: Text(L10n.Alert.Actions.deleteChannelTitle),
                    message: Text(L10n.Alert.Actions.deleteChannelMessage),
                    primaryButton: .destructive(Text(L10n.Alert.Actions.delete)) {
                        viewModel.delete(channel: channel)
                    },
                    secondaryButton: .cancel()
                )
            case let .muteChannel(channel):
                Alert(
                    title: Text(channel.isMuted ? L10n.Alert.Actions.unmuteChannel : L10n.Alert.Actions.muteChannel),
                    primaryButton: .default(Text(channel.isMuted ? L10n.Channel.Item.unmute : L10n.Channel.Item.mute)) {
                        viewModel.mute(channel: channel)
                    },
                    secondaryButton: .cancel()
                )
            default:
                Alert.defaultErrorAlert
            }
        }
        .modifier(viewFactory.makeChannelListHeaderViewModifier(options: ChannelListHeaderViewModifierOptions(title: title)))
        .navigationBarTitleDisplayMode(utils.channelListConfig.navigationBarDisplayMode)
    }

    private var usesAdaptiveSplitView: Bool {
        guard embedInNavigationView,
              horizontalSizeClass == .regular,
              utils.messageListConfig.iPadSplitViewEnabled else {
            return false
        }

        if #available(iOS 16, *) {
            return true
        } else {
            return false
        }
    }

    private var channelDestination: @MainActor (ChannelSelectionInfo) -> Factory.ChannelDestination {
        viewFactory.makeChannelDestination(options: ChannelDestinationOptions())
    }

    private var splitViewChannelDestination: @MainActor (ChannelSelectionInfo) -> Factory.ChannelDestination {
        viewFactory.makeChannelDestination(options: ChannelDestinationOptions(isInSplitView: true))
    }

    @ViewBuilder
    private func channelPopup() -> some View {
        switch viewModel.channelPopupType {
        case let .moreActions(channel):
            viewFactory.makeMoreChannelActionsView(
                options: MoreChannelActionsViewOptions(
                    channel: channel,
                    swipedChannelId: $viewModel.swipedChannelId,
                    onDismiss: {
                        withAnimation {
                            viewModel.channelPopupType = nil
                            viewModel.swipedChannelId = nil
                        }
                    },
                    onError: { error in
                        viewModel.showErrorPopup(error)
                    }
                )
            )
        default:
            EmptyView()
        }
    }

    @available(iOS 16.0, *)
    @ViewBuilder
    private func splitViewDetail() -> some View {
        NavigationStack {
            if let destination = viewModel.unifiedSearchDestination {
                viewFactory.makeUnifiedSearchDestination(options: UnifiedSearchDestinationOptions(destination))
            } else if let selectedChannel = viewModel.selectedChannel {
                splitViewChannelDestination(selectedChannel)
            } else {
                viewFactory.makeMessageListBackground(
                    options: MessageListBackgroundOptions(isInThread: false)
                )
                .accessibilityIdentifier("ChatChannelListSplitDetailPlaceholder")
            }
        }
        .id(splitViewDetailId)
    }

    private var splitViewDetailId: String? {
        if let destination = viewModel.unifiedSearchDestination {
            return "unified-search-\(destination.id)"
        }
        return viewModel.selectedChannel?.id
    }
}

private struct SplitViewSelectedChannelIdKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var splitViewSelectedChannelId: String? {
        get { self[SplitViewSelectedChannelIdKey.self] }
        set { self[SplitViewSelectedChannelIdKey.self] = newValue }
    }
}

extension ChatChannelListView where Factory == DefaultViewFactory {
    public init() {
        self.init(viewFactory: DefaultViewFactory.shared)
    }
}

public struct ChatChannelListContentView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    
    @Environment(\.horizontalSizeClass) var horizontalSizeClass

    private var viewFactory: Factory
    @ObservedObject private var viewModel: ChatChannelListViewModel
    private var channelDestination: (@MainActor (ChannelSelectionInfo) -> Factory.ChannelDestination)?
    private var onItemTap: @MainActor (ChatChannel) -> Void

    public init(
        viewFactory: Factory,
        viewModel: ChatChannelListViewModel,
        channelDestination: (@MainActor (ChannelSelectionInfo) -> Factory.ChannelDestination)? = nil,
        onItemTap: (@MainActor (ChatChannel) -> Void)? = nil
    ) {
        self.viewFactory = viewFactory
        self.viewModel = viewModel
        self.channelDestination = channelDestination
        if let onItemTap {
            self.onItemTap = onItemTap
        } else {
            self.onItemTap = { channel in
                viewModel.selectedChannel = channel.channelSelectionInfo
            }
        }
    }

    // In a split view the channel or the user opens in the detail column. Otherwise the search pushes it,
    // and the tab bar is hidden while a pushed view is shown, like when a channel is opened from the list.
    private var unifiedSearchOptions: ChannelListUnifiedSearchViewOptions {
        if channelDestination == nil {
            return ChannelListUnifiedSearchViewOptions(
                searchText: viewModel.searchText,
                onChannelSelected: { [weak viewModel] selectionInfo in
                    guard let viewModel else { return }
                    viewModel.selectedChannel = selectionInfo
                    viewModel.unifiedSearchDestination = UnifiedSearchDestination(selectionInfo, isInSplitView: true)
                },
                onUserSelected: { [weak viewModel] destination in
                    guard let viewModel else { return }
                    viewModel.selectedChannel = nil
                    viewModel.unifiedSearchDestination = .user(
                        UnifiedSearchUserDestinationOptions(
                            user: destination.user,
                            channelController: destination.channelController,
                            isInSplitView: true
                        )
                    )
                }
            )
        }
        return ChannelListUnifiedSearchViewOptions(
            searchText: viewModel.searchText,
            onChannelWillBePushed: { [weak viewModel] in viewModel?.selectedChannel = $0 },
            onPushedViewChange: { [weak viewModel] isShowingPushedView in
                guard let viewModel else { return }
                if !isShowingPushedView, viewModel.selectedChannel != nil {
                    viewModel.selectedChannel = nil
                }
                // Publishing the same value again while the channel is being pushed can make its layout loop.
                if viewModel.hideTabBar != isShowingPushedView {
                    viewModel.hideTabBar = isShowingPushedView
                }
            }
        )
    }

    public var body: some View {
        VStack(spacing: 0) {
            viewFactory.makeChannelListTopView(
                options: ChannelListTopViewOptions()
            )
            
            // Unified search replaces the channel list as soon as the field is active, including while it is empty.
            if viewModel.searchType == .unified, viewModel.isSearching || viewModel.isUnifiedSearchPresented {
                viewFactory.makeChannelListUnifiedSearchView(options: unifiedSearchOptions)
            } else if viewModel.isSearching {
                viewFactory.makeSearchResultsView(
                    options: SearchResultsViewOptions(
                        selectedChannel: $viewModel.selectedChannel,
                        searchResults: viewModel.searchResults,
                        loadingSearchResults: viewModel.loadingSearchResults,
                        channelNaming: viewModel.name(forChannel:),
                        onSearchResultTap: { searchResult in
                            viewModel.selectedChannel = searchResult
                        },
                        onItemAppear: viewModel.loadAdditionalSearchResults(index:)
                    )
                )
            } else {
                ChannelList(
                    factory: viewFactory,
                    channels: viewModel.channels,
                    selectedChannel: $viewModel.selectedChannel,
                    swipedChannelId: $viewModel.swipedChannelId,
                    scrolledChannelId: $viewModel.scrolledChannelId,
                    scrollable: true,
                    onItemTap: onItemTap,
                    onItemAppear: { index in
                        viewModel.checkTabBarAppearance()
                        viewModel.checkForChannels(index: index)
                    },
                    channelDestination: channelDestination,
                    trailingSwipeRightButtonTapped: viewModel.onMuteTapped(channel:),
                    trailingSwipeLeftButtonTapped: viewModel.onMoreTapped(channel:),
                    leadingSwipeButtonTapped: { _ in }
                )
            }

            viewFactory.makeChannelListStickyFooterView(options: ChannelListStickyFooterViewOptions())
        }
        .modifier(viewFactory.styles.makeSearchableModifier(
            options: SearchableModifierOptions(
                searchText: $viewModel.searchText,
                isPresented: viewModel.searchType == .unified ? $viewModel.isUnifiedSearchPresented : nil
            )
        ))
        .background(Color(colors.backgroundCoreApp))
        .modifier(viewFactory.styles.makeChannelListContentModifier(options: ChannelListContentModifierOptions()))
    }
}
