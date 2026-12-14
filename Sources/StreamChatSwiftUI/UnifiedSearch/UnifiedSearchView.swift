//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// A full screen view searching users, channels and messages with one search field.
///
/// The results are grouped in sections, in the order People, Channels and Messages. Each section shows its first
/// results and opens its full list with "See all". People are only searched when enabled in `UnifiedSearchConfig`.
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
                UnifiedSearchContentView(factory: factory, viewModel: viewModel)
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
    ///   - onChannelWillBePushed: Called before the search pushes a channel on the navigation stack.
    ///   - onPushedViewChange: Called when the search starts or stops showing a pushed view, with `true` when one is shown.
    public init(
        factory: Factory = DefaultViewFactory.shared,
        searchText: String,
        viewModel: @autoclosure @escaping () -> UnifiedSearchViewModel? = nil,
        onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onPushedViewChange: (@MainActor (Bool) -> Void)? = nil
    ) {
        self.factory = factory
        self.searchText = searchText
        navigation = UnifiedSearchNavigationHandlers(
            onChannelSelected: onChannelSelected,
            onWillPushChannel: onChannelWillBePushed,
            onPushedChange: onPushedViewChange
        )
        _viewModel = StateObject(wrappedValue: viewModel() ?? ViewModelsFactory.makeUnifiedSearchViewModel())
    }

    public var body: some View {
        UnifiedSearchContentView(factory: factory, viewModel: viewModel, navigation: navigation)
            .onAppear {
                viewModel.searchText = searchText
            }
            .onChange(of: searchText) { newValue in
                viewModel.searchText = newValue
            }
            .accessibilityIdentifier("UnifiedSearchResultsView")
    }
}

// How the results are opened when the search is not the owner of the navigation.
struct UnifiedSearchNavigationHandlers {
    // Opens the channel instead of pushing it, for example in the detail column of a split view.
    var onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)?
    // Called before the search pushes a channel.
    var onWillPushChannel: (@MainActor (ChannelSelectionInfo) -> Void)?
    // Called when the search starts or stops showing a pushed view.
    var onPushedChange: (@MainActor (Bool) -> Void)?
}

/// The content of the unified search: the limit notice, the states and the results with their navigation.
struct UnifiedSearchContentView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens

    @ObservedObject var viewModel: UnifiedSearchViewModel
    @State private var selection = UnifiedSearchSelection()
    @State private var sectionNavigation = UnifiedSearchNavigationState<UnifiedSearchEntity>()

    private let factory: Factory
    private let navigation: UnifiedSearchNavigationHandlers

    init(
        factory: Factory,
        viewModel: UnifiedSearchViewModel,
        navigation: UnifiedSearchNavigationHandlers = UnifiedSearchNavigationHandlers()
    ) {
        self.factory = factory
        self.viewModel = viewModel
        self.navigation = navigation
    }

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.isSearchTextAtLimit {
                InlineNotificationView(
                    style: .warning,
                    title: L10n.UnifiedSearch.LimitNotice.title(UnifiedSearchQuery.maximumTextLength)
                )
                .padding(.horizontal, tokens.spacingMd)
                .padding(.bottom, tokens.spacingSm)
                .accessibilityIdentifier("UnifiedSearchLimitNotice")
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .modifier(UnifiedSearchOpeningSnackBarModifier(selection: $selection, bottomOffset: tokens.spacingMd))
        .background(Color(colors.backgroundCoreApp).ignoresSafeArea())
        .background(
            UnifiedSearchNavigationLink(state: $sectionNavigation, isDetailLink: false) { section in
                LazyView(
                    UnifiedSearchSectionListView(
                        factory: factory,
                        viewModel: viewModel,
                        section: section,
                        navigation: navigation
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
        switch viewModel.viewState {
        case .emptyQuery:
            factory.makeUnifiedSearchEmptyQueryView(
                options: UnifiedSearchEmptyQueryViewOptions(sections: viewModel.requestedSections)
            )
        case .loading:
            factory.makeUnifiedSearchLoadingView(
                options: UnifiedSearchLoadingViewOptions(
                    sections: viewModel.requestedSections,
                    titles: titles(for: viewModel.requestedSections),
                    itemsCount: viewModel.config.previewItemsCount
                )
            )
        case .results:
            results
        case .noResults:
            factory.makeUnifiedSearchNoResultsView(options: UnifiedSearchNoResultsViewOptions(query: viewModel.query))
        case .failed:
            factory.makeUnifiedSearchErrorView(
                options: UnifiedSearchErrorViewOptions(onRetry: { viewModel.retrySearch() })
            )
        }
    }

    private var results: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.sections, id: \.self) { section in
                    sectionView(section)
                }
            }
        }
        .modifier(UnifiedSearchKeyboardDismissModifier())
        .onDisappear { selection.cancelTask() }
        .accessibilityIdentifier("UnifiedSearchResultsList")
    }

    private func sectionView(_ section: UnifiedSearchEntity) -> some View {
        let hasError = viewModel.error(for: section) != nil
        var onSeeAll: (@MainActor () -> Void)?
        if viewModel.showsSeeAll(for: section) {
            onSeeAll = { sectionNavigation.show(section) }
        }
        return Group {
            factory.makeUnifiedSearchSectionHeader(
                options: UnifiedSearchSectionHeaderOptions(
                    section: section,
                    title: viewModel.title(for: section),
                    onSeeAll: onSeeAll
                )
            )
            if viewModel.reloadingSections.contains(section) {
                UnifiedSearchSkeletonRows(factory: factory, section: section, count: viewModel.config.previewItemsCount)
            } else if hasError {
                factory.makeUnifiedSearchSectionErrorView(
                    options: UnifiedSearchSectionErrorViewOptions(
                        section: section,
                        title: viewModel.errorTitle(for: section),
                        message: viewModel.errorMessage(for: section),
                        onRetry: { viewModel.retry(section) }
                    )
                )
            } else {
                UnifiedSearchSectionRows(
                    factory: factory,
                    viewModel: viewModel,
                    section: section,
                    limit: viewModel.config.previewItemsCount,
                    selection: $selection,
                    navigation: navigation
                )
            }
        }
    }

    private func titles(for sections: [UnifiedSearchEntity]) -> [UnifiedSearchEntity: String] {
        Dictionary(uniqueKeysWithValues: sections.map { ($0, viewModel.title(for: $0)) })
    }
}

struct UnifiedSearchSectionListView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    @ObservedObject private var viewModel: UnifiedSearchViewModel
    @State private var selection = UnifiedSearchSelection()
    @State private var hiddenTabBarBottomInset: CGFloat = 0
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let factory: Factory
    private let section: UnifiedSearchEntity
    private let navigation: UnifiedSearchNavigationHandlers

    init(
        factory: Factory,
        viewModel: UnifiedSearchViewModel,
        section: UnifiedSearchEntity,
        navigation: UnifiedSearchNavigationHandlers = UnifiedSearchNavigationHandlers()
    ) {
        self.factory = factory
        self.viewModel = viewModel
        self.section = section
        self.navigation = navigation
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                UnifiedSearchSectionRows(
                    factory: factory,
                    viewModel: viewModel,
                    section: section,
                    limit: nil,
                    selection: $selection,
                    navigation: navigation
                )
                if viewModel.hasMoreItems(in: section) {
                    if !viewModel.failedLoadMoreSections.contains(section) {
                        factory.makeUnifiedSearchLoadingItem(options: UnifiedSearchLoadingItemOptions(section: section))
                            .id(viewModel.itemsCount(of: section))
                            .onAppear {
                                viewModel.loadMore(section)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(L10n.UnifiedSearch.LoadMore.loading))
                            .accessibilityIdentifier("UnifiedSearchLoadingMoreView")
                    } else if !viewModel.isShowingSnackBar {
                        // The snack bar offers the retry while it shows, so the list offers it once it is gone.
                        factory.makeUnifiedSearchLoadMoreErrorView(
                            options: UnifiedSearchLoadMoreErrorViewOptions(section: section) {
                                viewModel.loadMore(section)
                            }
                        )
                    }
                }
            }
            .padding(.bottom, hiddenTabBarBottomInset)
        }
        .onDisappear {
            selection.cancelTask()
            viewModel.snackBarText = nil
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // The snack bar of this list only tells that its next page failed. Its button stays while it hides,
        // which starts as soon as the button loads the page again.
        .snackBar(
            text: $viewModel.snackBarText,
            icon: images.snackBarError,
            action: SnackBarAction(title: L10n.UnifiedSearch.Error.retry) { viewModel.loadMore(section) },
            bottomOffset: tokens.spacingMd + hiddenTabBarBottomInset
        )
        .modifier(
            UnifiedSearchOpeningSnackBarModifier(
                selection: $selection,
                bottomOffset: tokens.spacingMd + hiddenTabBarBottomInset
            )
        )
        // A hidden tab bar still takes its space from the safe area, so the list ignores it and keeps the window's own inset.
        .ignoresSafeArea(.container, edges: hiddenTabBarBottomInset > 0 ? .bottom : [])
        .background(
            TabBarAccessor { tabBar in
                guard horizontalSizeClass != .regular, tabBar.isHidden else { return }
                hiddenTabBarBottomInset = tabBar.window?.safeAreaInsets.bottom ?? 0
            }
        )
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
                    .accessibilityIdentifier("UnifiedSearchSectionListBackButton")
                }
            }
            ToolbarItem(placement: .principal) {
                factory.makeUnifiedSearchSeeAllTitleView(
                    options: UnifiedSearchSeeAllTitleViewOptions(
                        section: section,
                        title: viewModel.title(for: section),
                        query: viewModel.query
                    )
                )
            }
        }
        .accessibilityIdentifier("UnifiedSearchSectionListView")
    }

    // The sidebar of a split view shows no back button for a view pushed inside it.
    private var showsOwnBackButton: Bool {
        navigation.onChannelSelected != nil
    }
}

struct UnifiedSearchSectionRows<Factory: ViewFactory>: View {
    let factory: Factory
    @ObservedObject var viewModel: UnifiedSearchViewModel
    let section: UnifiedSearchEntity
    let limit: Int?
    @Binding var selection: UnifiedSearchSelection
    var navigation = UnifiedSearchNavigationHandlers()

    var body: some View {
        Group {
            switch section {
            case .users:
                ForEach(limited(viewModel.users?.items ?? []), id: \.id) { user in
                    row(identifier: "UnifiedSearchUserItem") {
                        guard viewModel.canSelect(user) else { return }
                        if navigation.onChannelSelected != nil {
                            showWhenLoaded { await viewModel.channelSelectionInfo(for: user) }
                            return
                        }
                        selection.cancelTask()
                        selection.userNavigation.show(
                            UnifiedSearchUserSelection(
                                user: user,
                                channelController: viewModel.directMessageChannelController(for: user)
                            )
                        )
                    } content: {
                        factory.makeUnifiedSearchUserItem(
                            options: UnifiedSearchUserItemOptions(user: user, handle: viewModel.handle(for: user))
                        )
                    }
                }
            case .channels:
                ForEach(limited(viewModel.channels?.items ?? []), id: \.cid) { channel in
                    row(identifier: "UnifiedSearchChannelItem") {
                        selection.cancelTask()
                        show(viewModel.channelSelectionInfo(for: channel))
                    } content: {
                        factory.makeUnifiedSearchChannelItem(
                            options: UnifiedSearchChannelItemOptions(
                                channel: channel,
                                channelName: viewModel.name(for: channel)
                            )
                        )
                    }
                }
            case .messages:
                ForEach(limited(viewModel.messages?.items ?? [])) { messageResult in
                    row(identifier: "UnifiedSearchMessageItem") {
                        showWhenLoaded { await viewModel.channelSelectionInfo(for: messageResult) }
                    } content: {
                        factory.makeUnifiedSearchMessageItem(
                            options: UnifiedSearchMessageItemOptions(messageResult: messageResult, query: viewModel.query)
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

    // The channel is shown once loaded, unless another row was selected or the list went away meanwhile.
    private func showWhenLoaded(_ loadInfo: @escaping @MainActor () async -> ChannelSelectionInfo?) {
        selection.cancelTask()
        viewModel.snackBarText = nil
        selection.opening = .loading
        selection.task = Task {
            let info = await loadInfo()
            guard !Task.isCancelled else { return }
            guard let info else {
                selection.opening = .failed(retry: { showWhenLoaded(loadInfo) })
                return
            }
            selection.opening = nil
            show(info)
        }
    }

    private func limited<Item>(_ items: [Item]) -> [Item] {
        guard let limit else { return items }
        return Array(items.prefix(max(limit, 0)))
    }

    private func row<Content: View>(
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

struct UnifiedSearchSectionErrorView: View {
    @Injected(\.tokens) private var tokens

    let title: String
    let message: String?
    let retryAccessibilityIdentifier: String
    let onRetry: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: tokens.spacingSm) {
            InlineNotificationView(style: .error, title: title, subtitle: message)
            UnifiedSearchRetryButton(accessibilityIdentifier: retryAccessibilityIdentifier, onRetry: onRetry)
                .background(
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onRetry)
                        .accessibilityHidden(true)
                )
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

struct UnifiedSearchLoadMoreErrorView: View {
    @Injected(\.tokens) private var tokens

    let onRetry: @MainActor () -> Void

    var body: some View {
        UnifiedSearchRetryButton(accessibilityIdentifier: "UnifiedSearchLoadMoreRetryButton", onRetry: onRetry)
            .padding(.vertical, tokens.spacingSm)
            .frame(maxWidth: .infinity)
    }
}

struct UnifiedSearchUserDestinationView<Factory: ViewFactory>: View {
    @Injected(\.images) private var images

    let factory: Factory
    let channelController: ChatChannelController?

    var body: some View {
        if let channelController {
            ChatChannelView(viewFactory: factory, channelController: channelController)
        } else {
            EmptyContentView(
                image: images.noContent,
                title: L10n.UnifiedSearch.Error.title,
                description: L10n.UnifiedSearch.Error.message,
                descriptionMaxWidth: UnifiedSearchMetrics.emptyStateDescriptionWidth
            )
            .accessibilityIdentifier("UnifiedSearchUserDestinationErrorView")
        }
    }
}

struct UnifiedSearchUserSelection {
    let user: ChatUser
    let channelController: ChatChannelController?
}

// What the rows of a list opened, and the task loading the channel of the last selected row.
struct UnifiedSearchSelection {
    enum Opening {
        case loading
        case failed(retry: @MainActor () -> Void)
    }

    var channelNavigation = UnifiedSearchNavigationState<ChannelSelectionInfo>()
    var userNavigation = UnifiedSearchNavigationState<UnifiedSearchUserSelection>()
    var task: Task<Void, Never>?
    var opening: Opening?

    var openingText: String? {
        get {
            switch opening {
            case .loading: L10n.UnifiedSearch.Open.loading
            case .failed: L10n.UnifiedSearch.Open.error
            case nil: nil
            }
        }
        set {
            guard newValue == nil else { return }
            opening = nil
        }
    }

    mutating func cancelTask() {
        task?.cancel()
        task = nil
        opening = nil
    }
}

// Shows that the channel of the selected row is loading, or that it failed to load.
struct UnifiedSearchOpeningSnackBarModifier: ViewModifier {
    @Injected(\.images) private var images

    @Binding var selection: UnifiedSearchSelection
    let bottomOffset: CGFloat

    func body(content: Content) -> some View {
        content.snackBar(
            text: $selection.openingText,
            icon: images.snackBarError,
            showsSpinner: isLoading,
            duration: isLoading ? .infinity : nil,
            action: retryAction,
            bottomOffset: bottomOffset
        )
    }

    private var isLoading: Bool {
        if case .loading = selection.opening { return true }
        return false
    }

    private var retryAction: SnackBarAction? {
        guard case let .failed(retry) = selection.opening else { return nil }
        return SnackBarAction(title: L10n.UnifiedSearch.Error.retry, action: retry)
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
                    LazyView(factory.makeChannelDestination(options: ChannelDestinationOptions())(selectionInfo))
                }
            )
            .background(
                UnifiedSearchNavigationLink(state: $selection.userNavigation) { userSelection in
                    LazyView(
                        factory.makeUnifiedSearchUserDestination(
                            options: UnifiedSearchUserDestinationOptions(
                                user: userSelection.user,
                                channelController: userSelection.channelController
                            )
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
