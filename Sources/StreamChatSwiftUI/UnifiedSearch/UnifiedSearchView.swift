//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import StreamChat
import SwiftUI

/// A full screen view searching users, channels and messages with one search field.
///
/// The results are grouped in People, Channels and Messages sections, in the order of `UnifiedSearchConfig.sections`.
/// Each section shows its first results and opens its full list with "See all". People are only searched when
/// `UnifiedSearchConfig.sections` includes `.users`.
public struct UnifiedSearchView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors

    @StateObject private var viewModel: UnifiedSearchViewModel

    private let factory: Factory
    private let embedInNavigationView: Bool
    private let onCancel: @MainActor () -> Void

    /// Creates a unified search view.
    ///
    /// - Parameters:
    ///   - viewFactory: The view factory used for creating the views used by the search.
    ///   - viewModel: The view model providing the data. It is created once, when the view first appears. A view model
    ///   using the configuration of `Utils` is created when `nil`.
    ///   - embedInNavigationView: True, if the view should be embedded in a navigation stack. The results are pushed,
    ///   so pass false only when the view is already in a navigation stack.
    ///   - onCancel: Called when the cancel button of the search field is tapped, for example for dismissing the view.
    public init(
        viewFactory: Factory = DefaultViewFactory.shared,
        viewModel: @autoclosure @escaping () -> UnifiedSearchViewModel? = nil,
        embedInNavigationView: Bool = true,
        onCancel: @escaping @MainActor () -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel() ?? ViewModelsFactory.makeUnifiedSearchViewModel())
        factory = viewFactory
        self.embedInNavigationView = embedInNavigationView
        self.onCancel = onCancel
    }

    public var body: some View {
        NavigationContainerView(embedInNavigationView: embedInNavigationView) {
            VStack(spacing: 0) {
                SearchBar(text: $viewModel.searchText, focusesOnAppear: true, onCancel: onCancel)
                factory.makeUnifiedSearchContentView(
                    options: UnifiedSearchContentViewOptions(viewModel: viewModel)
                )
            }
            .background(Color(colors.backgroundCoreApp).ignoresSafeArea())
            .navigationBarTitle("")
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .accessibilityIdentifier("UnifiedSearchView")
    }
}

/// The results of the unified search for a text typed in a search field of your own, such as the one of the channel list.
///
/// Unlike `UnifiedSearchView`, it has no search field. It is shown by the channel list when searching with
/// `ChannelListSearchType.unified`.
public struct UnifiedSearchResultsView<Factory: ViewFactory>: View {
    @StateObject private var viewModel: UnifiedSearchViewModel

    private let factory: Factory
    private let searchText: String
    private let navigation: UnifiedSearchNavigationHandlers

    /// Creates the results of the unified search.
    /// - Parameters:
    ///   - factory: The factory used for the rows, the states and the views opened from the results.
    ///   - searchText: The text to search for. Changing it starts a new search.
    ///   - viewModel: The view model of the search. It is created once, when the view first appears. The default one
    ///   is created when `nil`.
    ///   - onChannelSelected: Opens a channel outside of the search, for example in the detail column of a split view.
    ///   When `nil`, the search pushes the channel on the navigation stack.
    ///   - onUserSelected: Opens a user outside of the search, for example in the detail column of a split view.
    ///   When `nil`, the search pushes the destination of the user on the navigation stack.
    ///   - onChannelWillBePushed: Called before the search pushes a channel on the navigation stack.
    ///   - onPushedViewChange: Called when the search starts or stops showing a pushed view, with `true` when one is shown.
    public init(
        factory: Factory = DefaultViewFactory.shared,
        searchText: String,
        viewModel: @autoclosure @escaping () -> UnifiedSearchViewModel? = nil,
        onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onUserSelected: (@MainActor (UnifiedSearchUserDestinationOptions) -> Void)? = nil,
        onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onPushedViewChange: (@MainActor (Bool) -> Void)? = nil
    ) {
        self.factory = factory
        self.searchText = searchText
        navigation = UnifiedSearchNavigationHandlers(
            onChannelSelected: onChannelSelected,
            onUserSelected: onUserSelected,
            onWillPushChannel: onChannelWillBePushed,
            onPushedChange: onPushedViewChange
        )
        _viewModel = StateObject(wrappedValue: viewModel() ?? ViewModelsFactory.makeUnifiedSearchViewModel())
    }

    public var body: some View {
        factory.makeUnifiedSearchContentView(
            options: UnifiedSearchContentViewOptions(viewModel: viewModel, navigation: navigation)
        )
        // `onChange(of:)` runs at most once per frame, so it would lose a keystroke typed in the same frame as the
        // one before. The text is compared on every update instead. It is compared once capped, since the view model
        // caps a text over the limit, and writing it again would update the view again, forever.
        .onReceive(Just(searchText)) { searchText in
            if viewModel.searchText != UnifiedSearchViewModel.cappedSearchText(searchText) {
                viewModel.searchText = searchText
            }
        }
        .accessibilityIdentifier("UnifiedSearchResultsView")
    }
}

// How the results are opened when the search is not the owner of the navigation.
struct UnifiedSearchNavigationHandlers {
    // Opens the channel instead of pushing it, for example in the detail column of a split view.
    var onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)?
    // Opens the user instead of pushing its destination.
    var onUserSelected: (@MainActor (UnifiedSearchUserDestinationOptions) -> Void)?
    // Called before the search pushes a channel.
    var onWillPushChannel: (@MainActor (ChannelSelectionInfo) -> Void)?
    // Called when the search starts or stops showing a pushed view.
    var onPushedChange: (@MainActor (Bool) -> Void)?
}

/// The content of the unified search: the limit notice, the states and the results with their navigation.
///
/// Pass `top` and `bottom` to show sections of your own above or below the built-in ones. The search does not query
/// those sections.
public struct UnifiedSearchContentView<Factory: ViewFactory, Top: View, Bottom: View>: View {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens

    @ObservedObject var viewModel: UnifiedSearchViewModel
    @State private var selection = UnifiedSearchSelection()
    @State private var sectionNavigation = UnifiedSearchNavigationState<UnifiedSearchEntity>()

    private let factory: Factory
    private let navigation: UnifiedSearchNavigationHandlers
    private let top: (UnifiedSearchCustomSectionsViewOptions) -> Top
    private let bottom: (UnifiedSearchCustomSectionsViewOptions) -> Bottom

    public init(
        factory: Factory,
        options: UnifiedSearchContentViewOptions,
        top: @escaping (UnifiedSearchCustomSectionsViewOptions) -> Top,
        bottom: @escaping (UnifiedSearchCustomSectionsViewOptions) -> Bottom
    ) {
        self.factory = factory
        viewModel = options.viewModel
        navigation = options.navigation
        self.top = top
        self.bottom = bottom
    }

    public var body: some View {
        VStack(spacing: 0) {
            if viewModel.isSearchTextAtLimit {
                UnifiedSearchLimitNoticeView(maximumTextLength: UnifiedSearchQuery.maximumTextLength)
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(colors.backgroundCoreApp).ignoresSafeArea())
        .background(
            UnifiedSearchNavigationLink(state: $sectionNavigation, isDetailLink: false) { section in
                LazyView(
                    factory.makeUnifiedSearchEntityResultsView(
                        options: UnifiedSearchEntityResultsViewOptions(
                            entity: section,
                            viewModel: viewModel,
                            onChannelSelected: navigation.onChannelSelected,
                            onUserSelected: navigation.onUserSelected,
                            onChannelWillBePushed: navigation.onWillPushChannel
                        )
                    )
                )
            }
        )
        .modifier(UnifiedSearchDestinationsModifier(factory: factory, selection: $selection))
        .onChange(of: isShowingPushedView) { isShowingPushedView in
            navigation.onPushedChange?(isShowingPushedView)
        }
    }

    private var isShowingPushedView: Bool {
        selection.channelNavigation.isActive || selection.userNavigation.isActive || sectionNavigation.isActive
    }

    @ViewBuilder private var content: some View {
        if viewModel.isEmptyQuery {
            UnifiedSearchEmptyQueryView()
        } else if viewModel.isLoading {
            UnifiedSearchLoadingView(
                sections: viewModel.requestedSections,
                titles: titles(for: viewModel.requestedSections),
                itemsCount: viewModel.config.previewItemsCount
            )
        } else if viewModel.isFailed {
            UnifiedSearchErrorView(onRetry: { viewModel.retrySearch() })
        } else if viewModel.isEmpty {
            UnifiedSearchNoResultsView(query: viewModel.query)
        } else {
            results
        }
    }

    private var results: some View {
        let options = customSectionsOptions
        return ScrollView {
            LazyVStack(spacing: 0) {
                top(options)
                if viewModel.viewState == .failed && viewModel.sections.isEmpty {
                    // The custom sections keep the list on screen, so the failed request is told here.
                    UnifiedSearchSectionErrorView(
                        title: L10n.UnifiedSearch.Error.title,
                        message: L10n.UnifiedSearch.Error.message,
                        retryAccessibilityIdentifier: "UnifiedSearchRetryButton",
                        onRetry: { viewModel.retrySearch() }
                    )
                    .accessibilityIdentifier("UnifiedSearchRequestErrorView")
                }
                ForEach(viewModel.requestedSections, id: \.self) { section in
                    // The controller keeps the results of the previous text until the new ones arrive.
                    if viewModel.viewState == .loading {
                        factory.makeUnifiedSearchSection(
                            options: sectionOptions(section, showsLoadingRows: true, allowsSeeAll: false)
                        )
                    } else if viewModel.sections.contains(section) {
                        factory.makeUnifiedSearchSection(
                            options: sectionOptions(
                                section,
                                showsLoadingRows: viewModel.reloadingSections.contains(section),
                                allowsSeeAll: true
                            )
                        )
                    }
                }
                bottom(options)
            }
        }
        .modifier(UnifiedSearchKeyboardDismissModifier())
        .onDisappear { viewModel.cancelOpening(for: selection.id) }
        .accessibilityIdentifier("UnifiedSearchResultsList")
    }

    private var customSectionsOptions: UnifiedSearchCustomSectionsViewOptions {
        UnifiedSearchCustomSectionsViewOptions(
            query: viewModel.requestedText,
            viewModel: viewModel,
            onChannelSelected: { info in
                viewModel.cancelOpening()
                if let onChannelSelected = navigation.onChannelSelected {
                    onChannelSelected(info)
                } else {
                    navigation.onWillPushChannel?(info)
                    selection.channelNavigation.show(info)
                }
            },
            onUserSelected: { destination in
                viewModel.cancelOpening()
                if let onUserSelected = navigation.onUserSelected {
                    onUserSelected(destination)
                } else {
                    selection.userNavigation.show(destination)
                }
            }
        )
    }

    private func sectionOptions(
        _ section: UnifiedSearchEntity,
        showsLoadingRows: Bool,
        allowsSeeAll: Bool
    ) -> UnifiedSearchSectionOptions {
        var seeAll: (@MainActor () -> Void)?
        if allowsSeeAll, viewModel.showsSeeAll(for: section) {
            seeAll = { sectionNavigation.show(section) }
        }
        return UnifiedSearchSectionOptions(
            entity: section,
            viewModel: viewModel,
            title: viewModel.title(for: section),
            onShowAllResults: seeAll,
            showsHeader: true,
            showsLoadingRows: showsLoadingRows,
            error: showsLoadingRows ? nil : viewModel.error(for: section),
            previewLimit: viewModel.config.previewItemsCount,
            selection: $selection,
            navigation: navigation
        )
    }

    private func titles(for sections: [UnifiedSearchEntity]) -> [UnifiedSearchEntity: String] {
        Dictionary(sections.map { ($0, viewModel.title(for: $0)) }, uniquingKeysWith: { first, _ in first })
    }
}

extension UnifiedSearchContentView where Top == EmptyView, Bottom == EmptyView {
    /// Creates the content of the unified search with the built-in sections only.
    public init(factory: Factory, options: UnifiedSearchContentViewOptions) {
        self.init(factory: factory, options: options, top: { _ in EmptyView() }, bottom: { _ in EmptyView() })
    }
}

/// The full results of one entity of the unified search, opened with **See all**.
public struct UnifiedSearchEntityResultsView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    @ObservedObject private var viewModel: UnifiedSearchViewModel
    @State private var selection = UnifiedSearchSelection()
    @State private var hiddenTabBarBottomInset: CGFloat = 0
    @Environment(\.presentationMode) private var presentationMode

    private let factory: Factory
    private let entity: UnifiedSearchEntity
    private let navigation: UnifiedSearchNavigationHandlers

    public init(
        factory: Factory,
        viewModel: UnifiedSearchViewModel,
        entity: UnifiedSearchEntity,
        onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onUserSelected: (@MainActor (UnifiedSearchUserDestinationOptions) -> Void)? = nil,
        onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)? = nil
    ) {
        self.factory = factory
        self.viewModel = viewModel
        self.entity = entity
        navigation = UnifiedSearchNavigationHandlers(
            onChannelSelected: onChannelSelected,
            onUserSelected: onUserSelected,
            onWillPushChannel: onChannelWillBePushed
        )
    }

    public var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                factory.makeUnifiedSearchSection(
                    options: UnifiedSearchSectionOptions(
                        entity: entity,
                        viewModel: viewModel,
                        title: viewModel.title(for: entity),
                        onShowAllResults: nil,
                        showsHeader: false,
                        showsLoadingRows: false,
                        error: nil,
                        previewLimit: nil,
                        selection: $selection,
                        navigation: navigation
                    )
                )
                if viewModel.hasMoreItems(in: entity) {
                    if !viewModel.failedLoadMoreSections.contains(entity) {
                        UnifiedSearchSkeletonRow(section: entity)
                            .id(viewModel.itemsCount(of: entity))
                            .onAppear {
                                viewModel.loadMore(entity)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(L10n.UnifiedSearch.LoadMore.loading))
                            .accessibilityIdentifier("UnifiedSearchLoadingMoreView")
                    } else if !viewModel.isShowingSnackBar {
                        // The snack bar offers the retry while it shows, so the list offers it once it is gone.
                        UnifiedSearchLoadMoreErrorView(onRetry: { viewModel.loadMore(entity) })
                    }
                }
            }
            .padding(.bottom, hiddenTabBarBottomInset)
        }
        .onDisappear {
            viewModel.cancelOpening(for: selection.id)
            viewModel.snackBarText = nil
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // The snack bar of this list only tells that its next page failed. Its button stays while it hides,
        // which starts as soon as the button loads the page again.
        .snackBar(
            text: $viewModel.snackBarText,
            icon: images.snackBarError,
            action: SnackBarAction(title: L10n.UnifiedSearch.Error.retry) { viewModel.loadMore(entity) },
            bottomOffset: tokens.spacingMd + hiddenTabBarBottomInset
        )
        .modifier(HiddenTabBarBottomInsetModifier(bottomInset: $hiddenTabBarBottomInset))
        .background(Color(colors.backgroundCoreApp).ignoresSafeArea())
        .modifier(UnifiedSearchDestinationsModifier(factory: factory, selection: $selection))
        .background(UnifiedSearchInertNavigationLink())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(showsOwnBackButton)
        .toolbarThemed {
            ToolbarItem(placement: .navigationBarLeading) {
                if showsOwnBackButton {
                    Button {
                        presentationMode.wrappedValue.dismiss()
                    } label: {
                        Image(systemName: "chevron.backward")
                            .foregroundColor(Color(colors.navigationBarTitle))
                    }
                    .accessibilityLabel(Text(L10n.UnifiedSearch.SeeAll.back))
                    .accessibilityIdentifier("UnifiedSearchEntityResultsBackButton")
                }
            }
            ToolbarItem(placement: .principal) {
                UnifiedSearchSeeAllTitleView(title: viewModel.title(for: entity), query: viewModel.query)
            }
        }
        .accessibilityIdentifier("UnifiedSearchEntityResultsView")
    }

    // The sidebar of a split view shows no back button for a view pushed inside it.
    private var showsOwnBackButton: Bool {
        navigation.onChannelSelected != nil
    }
}

/// One section of the unified search: its header, its rows, its error or its placeholder rows.
///
/// Pass `row` to replace a row and keep the header, the error and the way a row opens its result. A row for another
/// entity can be `UnifiedSearchRowView`.
public struct UnifiedSearchSectionView<Row: View>: View {
    @ObservedObject private var viewModel: UnifiedSearchViewModel

    private let options: UnifiedSearchSectionOptions
    private let showsHeaderOverride: Bool?
    private let row: (UnifiedSearchRowContent) -> Row

    /// Creates the section.
    /// - Parameters:
    ///   - options: The section to show.
    ///   - showsHeader: Whether the section shows its header. `nil` uses `options.showsHeader`, so pass `false` to draw
    ///   your own header and keep the rows.
    ///   - row: The row of one result. The closure is a view builder, and the section opens the result when the row is tapped.
    public init(
        options: UnifiedSearchSectionOptions,
        showsHeader: Bool? = nil,
        @ViewBuilder row: @escaping (UnifiedSearchRowContent) -> Row
    ) {
        self.options = options
        showsHeaderOverride = showsHeader
        viewModel = options.viewModel
        self.row = row
    }

    public var body: some View {
        Group {
            if showsHeader {
                UnifiedSearchSectionHeader(entity: options.entity, title: options.title, onShowAllResults: options.onShowAllResults)
            }
            if options.showsLoadingRows {
                UnifiedSearchSkeletonRows(section: options.entity, count: options.previewLimit ?? viewModel.config.previewItemsCount)
            } else if let error = options.error {
                sectionError(error)
            } else {
                UnifiedSearchSectionRows(
                    viewModel: viewModel,
                    section: options.entity,
                    limit: options.previewLimit,
                    selection: options.selection,
                    navigation: options.navigation,
                    row: row
                )
            }
        }
    }

    private var showsHeader: Bool {
        showsHeaderOverride ?? options.showsHeader
    }

    private func sectionError(_ error: UnifiedSearchSectionError) -> some View {
        var onRetry: (@MainActor () -> Void)?
        if error.isRetryable {
            onRetry = { viewModel.retry(options.entity) }
        }
        return UnifiedSearchSectionErrorView(
            title: viewModel.errorTitle(for: options.entity, error: error),
            message: viewModel.errorMessage(for: options.entity, error: error),
            retryAccessibilityIdentifier: "UnifiedSearchSectionRetryButton-\(options.entity.rawValue)",
            onRetry: onRetry
        )
    }
}

extension UnifiedSearchSectionView {
    /// Creates the section with the default rows.
    public init<Factory: ViewFactory>(
        factory: Factory,
        options: UnifiedSearchSectionOptions,
        showsHeader: Bool? = nil
    ) where Row == UnifiedSearchRowView<Factory> {
        self.init(options: options, showsHeader: showsHeader) { content in
            UnifiedSearchRowView(factory: factory, content: content)
        }
    }
}

/// The default row of a unified search section.
public struct UnifiedSearchRowView<Factory: ViewFactory>: View {
    private let factory: Factory
    private let content: UnifiedSearchRowContent

    public init(factory: Factory, content: UnifiedSearchRowContent) {
        self.factory = factory
        self.content = content
    }

    public var body: some View {
        switch content.entity {
        case .users:
            if let user = content.user {
                UnifiedSearchUserItem(factory: factory, user: user, handle: content.userHandle ?? "")
            }
        case .channels:
            if let channel = content.channel {
                UnifiedSearchChannelItem(factory: factory, channel: channel, channelName: content.channelName ?? "")
            }
        case .messages:
            if let messageResult = content.messageResult {
                UnifiedSearchMessageItem(
                    factory: factory,
                    messageResult: messageResult,
                    query: content.query,
                    channelName: content.channelName
                )
            }
        default:
            EmptyView()
        }
    }
}

struct UnifiedSearchSectionRows<Row: View>: View {
    @ObservedObject var viewModel: UnifiedSearchViewModel
    let section: UnifiedSearchEntity
    let limit: Int?
    @Binding var selection: UnifiedSearchSelection
    var navigation = UnifiedSearchNavigationHandlers()
    let row: (UnifiedSearchRowContent) -> Row

    var body: some View {
        Group {
            switch section {
            case .users:
                ForEach(limited(viewModel.users?.items ?? []), id: \.id) { user in
                    rowButton(identifier: "UnifiedSearchUserItem") {
                        guard viewModel.canSelect(user) else { return }
                        if let destination = viewModel.storedUserDestination(for: user) {
                            viewModel.cancelOpening()
                            show(destination)
                        } else {
                            openWhenLoaded(
                                { await viewModel.loadUserDestination(for: user) },
                                show: show
                            )
                        }
                    } content: {
                        row(
                            UnifiedSearchRowContent(
                                entity: .users,
                                user: user,
                                userHandle: viewModel.handle(for: user),
                                channel: nil,
                                channelName: nil,
                                messageResult: nil,
                                query: viewModel.query
                            )
                        )
                    }
                }
            case .channels:
                ForEach(limited(viewModel.channels?.items ?? []), id: \.cid) { channel in
                    rowButton(identifier: "UnifiedSearchChannelItem") {
                        showChannel(channel)
                    } content: {
                        row(
                            UnifiedSearchRowContent(
                                entity: .channels,
                                user: nil,
                                userHandle: nil,
                                channel: channel,
                                channelName: viewModel.name(for: channel),
                                messageResult: nil,
                                query: viewModel.query
                            )
                        )
                    }
                }
            case .messages:
                ForEach(limited(viewModel.messages?.items ?? [])) { messageResult in
                    rowButton(identifier: "UnifiedSearchMessageItem") {
                        openWhenLoaded(
                            { await viewModel.channelSelectionInfo(for: messageResult) },
                            show: show
                        )
                    } content: {
                        row(
                            UnifiedSearchRowContent(
                                entity: .messages,
                                user: nil,
                                userHandle: nil,
                                channel: messageResult.channel,
                                channelName: messageResult.channel.map { viewModel.name(for: $0) },
                                messageResult: messageResult,
                                query: viewModel.query
                            )
                        )
                    }
                }
            default:
                EmptyView()
            }
        }
    }

    private func show(_ info: ChannelSelectionInfo) {
        if let onChannelSelected = navigation.onChannelSelected {
            onChannelSelected(info)
            return
        }
        navigation.onWillPushChannel?(info)
        selection.channelNavigation.show(info)
    }

    private func show(_ destination: UnifiedSearchUserDestinationOptions) {
        if let onUserSelected = navigation.onUserSelected {
            onUserSelected(destination)
            return
        }
        selection.userNavigation.show(destination)
    }

    private func showChannel(_ channel: ChatChannel) {
        if let info = viewModel.channelSelectionInfoIfLoaded(for: channel) {
            guard startOpen(retry: { showChannel(channel) }) else { return }
            show(info)
        } else {
            openWhenLoaded({ await viewModel.loadedChannelSelectionInfo(for: channel) }, show: show)
        }
    }

    // The destination is shown once loaded, unless another row was selected or the list went away meanwhile.
    private func openWhenLoaded<Destination>(
        _ load: @escaping @MainActor () async -> Destination?,
        show: @escaping @MainActor (Destination) -> Void
    ) {
        guard startOpen(retry: { openWhenLoaded(load, show: show) }) else { return }
        let owner = selection.id
        let task = Task {
            let destination = await load()
            guard !Task.isCancelled else { return }
            guard let destination else {
                viewModel.setOpening(.failed(retry: { openWhenLoaded(load, show: show) }), for: owner)
                return
            }
            viewModel.setOpening(nil, for: owner)
            show(destination)
        }
        viewModel.startOpening(owner: owner, task: task, opening: .loading)
    }

    // Opening waits on the socket while it is reconnecting, so a disconnected client fails immediately.
    // Try again shows Opening once more, and that snack bar is replaced by the error if it is still disconnected.
    private func startOpen(retry: @escaping @MainActor () -> Void) -> Bool {
        let isRetry = if case .failed = viewModel.opening { true } else { false }
        let owner = selection.id
        viewModel.cancelOpening()
        viewModel.snackBarText = nil
        guard viewModel.isConnected else {
            guard isRetry else {
                viewModel.startOpening(owner: owner, opening: .failed(retry: retry))
                return false
            }
            let task = Task { @MainActor in
                await Task.yield()
                guard !Task.isCancelled else { return }
                guard viewModel.isConnected else {
                    viewModel.setOpening(.failed(retry: retry), for: owner)
                    return
                }
                retry()
            }
            viewModel.startOpening(owner: owner, task: task, opening: .loading)
            return false
        }
        return true
    }

    private func limited<Item>(_ items: [Item]) -> [Item] {
        guard let limit else { return items }
        return Array(items.prefix(max(limit, 0)))
    }

    private func rowButton<Content: View>(
        identifier: String,
        action: @escaping @MainActor () -> Void,
        @ViewBuilder content: () -> Content
    ) -> some View {
        Button(action: action) {
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

/// The error shown in place of the results of a section of the unified search which failed.
public struct UnifiedSearchSectionErrorView: View {
    @Injected(\.tokens) private var tokens

    private let title: String
    private let message: String?
    private let retryAccessibilityIdentifier: String
    private let onRetry: (@MainActor () -> Void)?

    public init(
        title: String,
        message: String?,
        retryAccessibilityIdentifier: String,
        onRetry: (@MainActor () -> Void)?
    ) {
        self.title = title
        self.message = message
        self.retryAccessibilityIdentifier = retryAccessibilityIdentifier
        self.onRetry = onRetry
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: tokens.spacingSm) {
            InlineNotificationView(style: .error, title: title, subtitle: message)
            if let onRetry {
                UnifiedSearchRetryButton(accessibilityIdentifier: retryAccessibilityIdentifier, onRetry: onRetry)
                    .background(
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture(perform: onRetry)
                            .accessibilityHidden(true)
                    )
            }
        }
        .padding(.horizontal, tokens.spacingMd)
        .padding(.vertical, tokens.spacingSm)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct UnifiedSearchRetryButton: View {
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    let accessibilityIdentifier: String
    let onRetry: @MainActor () -> Void

    var body: some View {
        StreamTextButton(role: .secondary, style: .outline, size: .small) {
            onRetry()
        } text: {
            Text(L10n.UnifiedSearch.Error.retry)
                .font(fonts.bodyBold)
        }
        .accessibilityIdentifier(accessibilityIdentifier)
        .frame(minHeight: tokens.buttonHitTargetMinHeight)
    }
}

/// The notice shown above the unified search results when the search text reached its maximum length.
public struct UnifiedSearchLimitNoticeView: View {
    @Injected(\.tokens) private var tokens

    let maximumTextLength: Int

    public init(maximumTextLength: Int) {
        self.maximumTextLength = maximumTextLength
    }

    public var body: some View {
        InlineNotificationView(style: .warning, title: L10n.UnifiedSearch.LimitNotice.title(maximumTextLength))
            .padding(.horizontal, tokens.spacingMd)
            .padding(.bottom, tokens.spacingSm)
            .accessibilityIdentifier("UnifiedSearchLimitNotice")
    }
}

struct UnifiedSearchSeeAllTitleView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    let title: String
    let query: String

    var body: some View {
        VStack(spacing: tokens.spacingXxs) {
            Text(title)
                .font(fonts.headline)
                .foregroundColor(Color(colors.navigationBarTitle))
            Text(L10n.UnifiedSearch.SeeAll.subtitle(query))
                .font(fonts.subheadline)
                .foregroundColor(Color(colors.textSecondary))
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The row shown at the end of **See all** when its next page failed to load.
public struct UnifiedSearchLoadMoreErrorView: View {
    @Injected(\.tokens) private var tokens

    private let onRetry: @MainActor () -> Void

    public init(onRetry: @escaping @MainActor () -> Void) {
        self.onRetry = onRetry
    }

    public var body: some View {
        UnifiedSearchRetryButton(accessibilityIdentifier: "UnifiedSearchLoadMoreRetryButton", onRetry: onRetry)
            .padding(.vertical, tokens.spacingSm)
            .frame(maxWidth: .infinity)
    }
}

/// The direct message channel opened when a user is selected in the unified search.
///
/// An empty screen is shown when the channel can't be opened.
public struct UnifiedSearchUserDestinationView<Factory: ViewFactory>: View {
    @Injected(\.images) private var images

    private let factory: Factory
    private let channelController: ChatChannelController?
    private let isInSplitView: Bool

    public init(factory: Factory, channelController: ChatChannelController?, isInSplitView: Bool = false) {
        self.factory = factory
        self.channelController = channelController
        self.isInSplitView = isInSplitView
    }

    public var body: some View {
        if let channelController {
            ChatChannelView(
                viewFactory: factory,
                channelController: channelController,
                isInSplitView: isInSplitView
            )
            .id(ObjectIdentifier(channelController))
        } else {
            EmptyContentView(
                image: images.noContent,
                title: L10n.UnifiedSearch.Error.title,
                description: L10n.UnifiedSearch.Error.message,
                descriptionMaxWidth: UnifiedSearchEmptyQueryView.descriptionMaxWidth
            )
            .accessibilityIdentifier("UnifiedSearchUserDestinationErrorView")
        }
    }
}

// A view opened from the results, created by the slot of its kind.
enum UnifiedSearchDestination {
    case user(UnifiedSearchUserDestinationOptions)
    case channel(UnifiedSearchChannelDestinationOptions)
    case message(UnifiedSearchMessageDestinationOptions)

    init(_ selectionInfo: ChannelSelectionInfo, isInSplitView: Bool) {
        if let message = selectionInfo.message {
            self = .message(
                UnifiedSearchMessageDestinationOptions(
                    message: message,
                    channel: selectionInfo.channel,
                    isInSplitView: isInSplitView,
                    opensThreadDirectly: selectionInfo.opensThreadDirectly
                )
            )
        } else {
            self = .channel(
                UnifiedSearchChannelDestinationOptions(channel: selectionInfo.channel, isInSplitView: isInSplitView)
            )
        }
    }

    var id: String {
        switch self {
        case let .user(options): "user-\(options.user.id)"
        case let .channel(options): "channel-\(options.channel.cid.rawValue)"
        case let .message(options): "message-\(options.channel.cid.rawValue)-\(options.message.id)"
        }
    }

    var isUser: Bool {
        if case .user = self { return true }
        return false
    }
}

extension UnifiedSearchDestinationOptions {
    convenience init(_ destination: UnifiedSearchDestination) {
        switch destination {
        case let .user(options):
            self.init(userDestination: options)
        case let .channel(options):
            self.init(channelDestination: options)
        case let .message(options):
            self.init(messageDestination: options)
        }
    }
}

/// The screen opened when a result is selected in the unified search.
public struct UnifiedSearchDestinationView<Factory: ViewFactory>: View {
    private let factory: Factory
    let options: UnifiedSearchDestinationOptions

    public init(factory: Factory, options: UnifiedSearchDestinationOptions) {
        self.factory = factory
        self.options = options
    }

    public var body: some View {
        if let userDestination = options.userDestination {
            UnifiedSearchUserDestinationView(
                factory: factory,
                channelController: userDestination.channelController,
                isInSplitView: userDestination.isInSplitView
            )
        } else if let messageDestination = options.messageDestination {
            let selectionInfo = ChannelSelectionInfo(
                channel: messageDestination.channel,
                message: messageDestination.message,
                searchType: .messages,
                opensThreadDirectly: messageDestination.opensThreadDirectly
            )
            let destination = factory.makeChannelDestination(
                options: ChannelDestinationOptions(isInSplitView: messageDestination.isInSplitView)
            )(selectionInfo)
            if messageDestination.opensThreadDirectly,
               messageDestination.message.parentMessageId != nil {
                UnifiedSearchDirectThreadDestinationView(
                    factory: factory,
                    channel: messageDestination.channel,
                    isInSplitView: messageDestination.isInSplitView,
                    destination: destination
                )
            } else {
                destination
            }
        } else if let channelDestination = options.channelDestination {
            factory.makeChannelDestination(
                options: ChannelDestinationOptions(isInSplitView: channelDestination.isInSplitView)
            )(
                ChannelSelectionInfo(channel: channelDestination.channel, message: nil, searchType: .channels)
            )
        }
    }
}

struct UnifiedSearchDirectThreadDestinationView<Factory: ViewFactory>: View {
    @Injected(\.utils) private var utils

    let factory: Factory
    let channel: ChatChannel
    let isInSplitView: Bool
    let destination: Factory.ChannelDestination

    @State private var isVisible = false
    @State private var channelNavigation = UnifiedSearchNavigationState<ChannelSelectionInfo>()

    var body: some View {
        destination
            .onAppear { isVisible = true }
            .onDisappear { isVisible = false }
            .background(
                UnifiedSearchNavigationLink(
                    state: $channelNavigation,
                    isDetailLink: !isInSplitView
                ) { selectionInfo in
                    LazyView(
                        factory.makeChannelDestination(
                            options: ChannelDestinationOptions(isInSplitView: isInSplitView)
                        )(selectionInfo)
                    )
                }
            )
            .onReceive(
                NotificationCenter.default.publisher(
                    for: MessageRepliesConstants.channelMessageNavigationNotification
                )
            ) { notification in
                guard isVisible, !channelNavigation.isActive else { return }
                let controller = utils.channelControllerFactory.makeChannelController(for: channel.cid)
                guard let selectionInfo = Self.sentInChannelSelection(
                    from: notification,
                    channel: channel,
                    channelController: controller
                ) else {
                    return
                }
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                channelNavigation.show(selectionInfo)
            }
    }

    static func sentInChannelSelection(
        from notification: Notification,
        channel: ChatChannel,
        channelController: ChatChannelController
    ) -> ChannelSelectionInfo? {
        guard let messageId = notification.userInfo?[MessageRepliesConstants.channelMessageMessageId] as? String,
              let message = channelController.dataStore.message(id: messageId),
              message.cid == channel.cid else {
            return nil
        }
        return ChannelSelectionInfo(
            channel: channel,
            message: message,
            searchType: .messages,
            opensThreadDirectly: false,
            skipsThreadNavigation: true
        )
    }
}

// What the rows of a list opened.
struct UnifiedSearchSelection {
    let id = UUID()
    var channelNavigation = UnifiedSearchNavigationState<ChannelSelectionInfo>()
    var userNavigation = UnifiedSearchNavigationState<UnifiedSearchUserDestinationOptions>()
}

/// Shows the opening snack bar of the unified search over its content.
///
/// `makeUnifiedSearchContentView` and `makeUnifiedSearchEntityResultsView` apply it. A result that is opening shows
/// `UnifiedSearchOpeningSnackBar`.
public struct UnifiedSearchContainerViewModifier: ViewModifier {
    @Injected(\.tokens) private var tokens

    @ObservedObject private var viewModel: UnifiedSearchViewModel
    @State private var hiddenTabBarBottomInset: CGFloat = 0

    private let bottomOffset: CGFloat?
    private let adjustsForHiddenTabBar: Bool

    public init(options: UnifiedSearchContainerModifierOptions) {
        viewModel = options.viewModel
        bottomOffset = options.bottomOffset
        adjustsForHiddenTabBar = options.adjustsForHiddenTabBar
    }

    public func body(content: Content) -> some View {
        let state = viewModel.openingState
        content
            .overlay(
                Group {
                    if let state {
                        UnifiedSearchOpeningSnackBar(
                            options: UnifiedSearchOpeningViewOptions(
                                state: state,
                                onRetry: viewModel.onRetryOpening,
                                onDismiss: {
                                    withAnimation {
                                        viewModel.dismissOpening(if: state)
                                    }
                                }
                            )
                        )
                        .id(state)
                    }
                }
                .animation(.easeInOut, value: state)
                .offset(y: -((bottomOffset ?? tokens.spacingMd) + hiddenTabBarBottomInset)),
                alignment: .bottom
            )
            .modifier(
                HiddenTabBarBottomInsetModifier(
                    bottomInset: $hiddenTabBarBottomInset,
                    isEnabled: adjustsForHiddenTabBar
                )
            )
    }
}

/// The view shown while a selected result opens, and when it fails to open.
///
/// A snack bar with a spinner while the channel loads, and with a retry button when it failed to load.
public struct UnifiedSearchOpeningSnackBar: View {
    @Injected(\.images) private var images

    let options: UnifiedSearchOpeningViewOptions

    public init(options: UnifiedSearchOpeningViewOptions) {
        self.options = options
    }

    public var body: some View {
        snackBar
    }

    var snackBar: SnackBarView {
        SnackBarView(
            text: options.state == .loading ? L10n.UnifiedSearch.Open.loading : L10n.UnifiedSearch.Open.error,
            icon: images.snackBarError,
            showsSpinner: options.state == .loading,
            duration: options.state == .loading ? .infinity : nil,
            onDismiss: { StreamConcurrency.onMain { options.onDismiss() } },
            action: options.onRetry.map { SnackBarAction(title: L10n.UnifiedSearch.Error.retry, action: $0) }
        )
    }
}

struct UnifiedSearchNavigationState<Item> {
    var isActive = false
    private(set) var item: Item?

    mutating func show(_ item: Item) {
        self.item = item
        isActive = true
    }

    mutating func clearIfInactive() {
        guard !isActive else { return }
        item = nil
    }
}

struct UnifiedSearchNavigationLink<Item, Destination: View>: View {
    @Binding var state: UnifiedSearchNavigationState<Item>
    var isDetailLink = true
    @ViewBuilder let destination: (Item) -> Destination

    var body: some View {
        NavigationLink(isActive: $state.isActive) {
            if let item = state.item {
                destination(item)
            }
        } label: {
            EmptyView()
        }
        .isDetailLink(isDetailLink)
        .opacity(0)
        .accessibilityHidden(true)
        .onChange(of: state.isActive) { isActive in
            guard !isActive else { return }
            DispatchQueue.main.async {
                state.clearIfInactive()
            }
        }
    }
}

struct UnifiedSearchDestinationsModifier<Factory: ViewFactory>: ViewModifier {
    let factory: Factory
    @Binding var selection: UnifiedSearchSelection

    func body(content: Content) -> some View {
        content
            .background(
                UnifiedSearchNavigationLink(state: $selection.channelNavigation) { selectionInfo in
                    LazyView(
                        factory.makeUnifiedSearchDestination(
                            options: UnifiedSearchDestinationOptions(UnifiedSearchDestination(selectionInfo, isInSplitView: false))
                        )
                    )
                }
            )
            .background(
                UnifiedSearchNavigationLink(state: $selection.userNavigation) { destination in
                    LazyView(
                        factory.makeUnifiedSearchDestination(
                            options: UnifiedSearchDestinationOptions(userDestination: destination)
                        )
                    )
                }
            )
    }
}

// A pushed view with exactly two navigation links pops by itself on iOS 14.5 and later 14 versions.
private struct UnifiedSearchInertNavigationLink: View {
    var body: some View {
        if #available(iOS 15.0, *) {
            EmptyView()
        } else {
            NavigationLink(destination: EmptyView()) {
                EmptyView()
            }
            .opacity(0)
            .accessibilityHidden(true)
        }
    }
}

private struct UnifiedSearchKeyboardDismissModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.scrollDismissesKeyboard(.immediately)
        } else {
            content
        }
    }
}
