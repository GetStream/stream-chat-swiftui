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
        UnifiedSearchContentView(factory: factory, viewModel: viewModel, navigation: navigation)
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
                factory.makeUnifiedSearchLimitNoticeView(
                    options: UnifiedSearchLimitNoticeViewOptions(maximumTextLength: UnifiedSearchQuery.maximumTextLength)
                )
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .modifier(UnifiedSearchOpeningModifier(factory: factory, selection: $selection, bottomOffset: tokens.spacingMd))
        .background(Color(colors.backgroundCoreApp).ignoresSafeArea())
        .background(
            UnifiedSearchNavigationLink(state: $sectionNavigation, isDetailLink: false) { section in
                LazyView(
                    factory.makeUnifiedSearchSectionListView(
                        options: UnifiedSearchSectionListViewOptions(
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
            factory.makeUnifiedSearchEmptyQueryView(
                options: UnifiedSearchEmptyQueryViewOptions(sections: viewModel.requestedSections)
            )
        } else if viewModel.isLoading {
            factory.makeUnifiedSearchLoadingView(
                options: UnifiedSearchLoadingViewOptions(
                    sections: viewModel.requestedSections,
                    titles: titles(for: viewModel.requestedSections),
                    itemsCount: viewModel.config.previewItemsCount
                )
            )
        } else if viewModel.isFailed {
            factory.makeUnifiedSearchErrorView(
                options: UnifiedSearchErrorViewOptions(
                    sectionErrors: viewModel.sectionErrors,
                    onRetry: { viewModel.retrySearch() }
                )
            )
        } else if viewModel.isEmpty {
            factory.makeUnifiedSearchNoResultsView(options: UnifiedSearchNoResultsViewOptions(query: viewModel.query))
        } else {
            results
        }
    }

    private var results: some View {
        let options = customSectionsOptions
        return ScrollView {
            LazyVStack(spacing: 0) {
                factory.makeUnifiedSearchTopSectionsView(options: options)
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
                        loadingSection(section)
                    } else if viewModel.sections.contains(section) {
                        sectionView(section)
                    }
                }
                factory.makeUnifiedSearchBottomSectionsView(options: options)
            }
        }
        .modifier(UnifiedSearchKeyboardDismissModifier())
        .onDisappear { selection.cancelTask() }
        .accessibilityIdentifier("UnifiedSearchResultsList")
    }

    private var customSectionsOptions: UnifiedSearchCustomSectionsViewOptions {
        UnifiedSearchCustomSectionsViewOptions(
            query: viewModel.requestedText,
            viewModel: viewModel,
            onChannelSelected: { info in
                selection.cancelTask()
                if let onChannelSelected = navigation.onChannelSelected {
                    onChannelSelected(info)
                } else {
                    navigation.onWillPushChannel?(info)
                    selection.channelNavigation.show(info)
                }
            },
            onUserSelected: { destination in
                selection.cancelTask()
                if let onUserSelected = navigation.onUserSelected {
                    onUserSelected(destination)
                } else {
                    selection.userNavigation.show(destination)
                }
            }
        )
    }

    // The list is already on screen because `hasCustomSectionResults` is true, while the built-in sections load.
    private func loadingSection(_ section: UnifiedSearchEntity) -> some View {
        Group {
            factory.makeUnifiedSearchSectionHeader(
                options: UnifiedSearchSectionHeaderOptions(
                    entity: section,
                    title: viewModel.title(for: section),
                    onSeeAll: nil
                )
            )
            UnifiedSearchSkeletonRows(factory: factory, section: section, count: viewModel.config.previewItemsCount)
        }
    }

    private func sectionView(_ section: UnifiedSearchEntity) -> some View {
        let error = viewModel.error(for: section)
        var onSeeAll: (@MainActor () -> Void)?
        if viewModel.showsSeeAll(for: section) {
            onSeeAll = { sectionNavigation.show(section) }
        }
        return Group {
            factory.makeUnifiedSearchSectionHeader(
                options: UnifiedSearchSectionHeaderOptions(
                    entity: section,
                    title: viewModel.title(for: section),
                    onSeeAll: onSeeAll
                )
            )
            if viewModel.reloadingSections.contains(section) {
                UnifiedSearchSkeletonRows(factory: factory, section: section, count: viewModel.config.previewItemsCount)
            } else if let error {
                sectionErrorView(section, error: error)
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

    private func sectionErrorView(_ section: UnifiedSearchEntity, error: UnifiedSearchSectionError) -> some View {
        var onRetry: (@MainActor () -> Void)?
        if error.isRetryable {
            onRetry = { viewModel.retry(section) }
        }
        return factory.makeUnifiedSearchSectionErrorView(
            options: UnifiedSearchSectionErrorViewOptions(
                entity: section,
                error: error,
                title: viewModel.errorTitle(for: section, error: error),
                message: viewModel.errorMessage(for: section, error: error),
                onRetry: onRetry
            )
        )
    }

    private func titles(for sections: [UnifiedSearchEntity]) -> [UnifiedSearchEntity: String] {
        Dictionary(sections.map { ($0, viewModel.title(for: $0)) }, uniquingKeysWith: { first, _ in first })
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
                        factory.makeUnifiedSearchLoadingItem(options: UnifiedSearchLoadingItemOptions(entity: section))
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
                            options: UnifiedSearchLoadMoreErrorViewOptions(entity: section) {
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
            UnifiedSearchOpeningModifier(
                factory: factory,
                selection: $selection,
                bottomOffset: tokens.spacingMd + hiddenTabBarBottomInset
            )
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
                    .accessibilityIdentifier("UnifiedSearchSectionListBackButton")
                }
            }
            ToolbarItem(placement: .principal) {
                factory.makeUnifiedSearchSeeAllTitleView(
                    options: UnifiedSearchSeeAllTitleViewOptions(
                        entity: section,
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
                        selection.cancelTask()
                        let destination = UnifiedSearchUserDestinationOptions(
                            user: user,
                            channelController: viewModel.directMessageChannelController(for: user)
                        )
                        if let onUserSelected = navigation.onUserSelected {
                            onUserSelected(destination)
                        } else {
                            selection.userNavigation.show(destination)
                        }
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
                            options: UnifiedSearchMessageItemOptions(
                                messageResult: messageResult,
                                query: viewModel.query,
                                channelName: messageResult.channel.map { viewModel.name(for: $0) }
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
    let onRetry: (@MainActor () -> Void)?

    var body: some View {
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

struct UnifiedSearchLimitNoticeView: View {
    @Injected(\.tokens) private var tokens

    let maximumTextLength: Int

    var body: some View {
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
    var isInSplitView = false

    var body: some View {
        if let channelController {
            UnifiedSearchDirectMessageView(factory: factory, channelController: channelController, isInSplitView: isInSplitView)
                // Selecting the user again creates another controller, which loads the channel again.
                .id(ObjectIdentifier(channelController))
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

// The direct message channel, shown once loaded. A channel that fails to load shows an error with a retry button,
// since the channel view would otherwise keep loading.
struct UnifiedSearchDirectMessageView<Factory: ViewFactory>: View {
    @Injected(\.images) private var images

    let factory: Factory
    let isInSplitView: Bool
    @StateObject private var loader: UnifiedSearchChannelLoader

    init(factory: Factory, channelController: ChatChannelController, isInSplitView: Bool) {
        self.init(factory: factory, loader: UnifiedSearchChannelLoader(channelController: channelController), isInSplitView: isInSplitView)
    }

    init(factory: Factory, loader: @autoclosure @escaping () -> UnifiedSearchChannelLoader, isInSplitView: Bool) {
        self.factory = factory
        self.isInSplitView = isInSplitView
        _loader = StateObject(wrappedValue: loader())
    }

    var body: some View {
        Group {
            switch loader.state {
            case .loaded:
                ChatChannelView(viewFactory: factory, channelController: loader.channelController, isInSplitView: isInSplitView)
            case .loading:
                LoadingView()
                    .accessibilityIdentifier("UnifiedSearchDirectMessageLoadingView")
            case .failed:
                EmptyContentView(
                    image: images.noContent,
                    title: L10n.UnifiedSearch.Open.error,
                    description: L10n.UnifiedSearch.Error.message,
                    action: EmptyContentAction(title: L10n.UnifiedSearch.Error.retry, action: { loader.load() }),
                    descriptionMaxWidth: UnifiedSearchMetrics.emptyStateDescriptionWidth
                )
                .accessibilityIdentifier("UnifiedSearchDirectMessageErrorView")
            }
        }
        .onAppear { loader.loadIfNeeded() }
    }
}

// Loads the channel of a controller, which is created by the first load when it doesn't exist yet.
@MainActor final class UnifiedSearchChannelLoader: ObservableObject {
    enum State {
        case loading
        case loaded
        case failed
    }

    let channelController: ChatChannelController
    @Published private(set) var state: State

    init(channelController: ChatChannelController) {
        self.channelController = channelController
        state = channelController.channel == nil ? .loading : .loaded
    }

    private var isRequesting = false

    // Loads the channel the first time the view appears. A failed channel waits for the retry button.
    func loadIfNeeded() {
        guard state == .loading else { return }
        load()
    }

    func load() {
        guard state != .loaded, !isRequesting else { return }
        isRequesting = true
        state = .loading
        channelController.synchronize { [weak self] _ in
            guard let self else { return }
            isRequesting = false
            // A channel stored locally is shown even when it couldn't be updated.
            state = channelController.channel == nil ? .failed : .loaded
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
                    isInSplitView: isInSplitView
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

struct UnifiedSearchDestinationView<Factory: ViewFactory>: View {
    let factory: Factory
    let destination: UnifiedSearchDestination

    var body: some View {
        switch destination {
        case let .user(options):
            factory.makeUnifiedSearchUserDestination(options: options)
        case let .channel(options):
            factory.makeUnifiedSearchChannelDestination(options: options)
        case let .message(options):
            factory.makeUnifiedSearchMessageDestination(options: options)
        }
    }
}

// What the rows of a list opened, and the task loading the channel of the last selected row.
struct UnifiedSearchSelection {
    enum Opening {
        case loading
        case failed(retry: @MainActor () -> Void)
    }

    var channelNavigation = UnifiedSearchNavigationState<ChannelSelectionInfo>()
    var userNavigation = UnifiedSearchNavigationState<UnifiedSearchUserDestinationOptions>()
    var task: Task<Void, Never>?
    var opening: Opening?

    var openingState: UnifiedSearchOpeningState? {
        switch opening {
        case .loading: .loading
        case .failed: .failed
        case nil: nil
        }
    }

    mutating func cancelTask() {
        task?.cancel()
        task = nil
        opening = nil
    }
}

// Shows that the channel of the selected row is loading, or that it failed to load, with the view of the factory.
struct UnifiedSearchOpeningModifier<Factory: ViewFactory>: ViewModifier {
    let factory: Factory
    @Binding var selection: UnifiedSearchSelection
    let bottomOffset: CGFloat

    func body(content: Content) -> some View {
        content.overlay(
            Group {
                if let state = selection.openingState {
                    factory.makeUnifiedSearchOpeningView(
                        options: UnifiedSearchOpeningViewOptions(state: state, onRetry: retry, onDismiss: { dismiss(state) })
                    )
                    .id(state)
                }
            }
            .animation(.easeInOut, value: selection.openingState)
            .offset(y: -bottomOffset),
            alignment: .bottom
        )
    }

    private var retry: (@MainActor () -> Void)? {
        guard case let .failed(retry) = selection.opening else { return nil }
        return retry
    }

    // A state set since this one appeared stays, such as the loading state that the retry shows.
    private func dismiss(_ state: UnifiedSearchOpeningState) {
        guard selection.openingState == state else { return }
        withAnimation {
            selection.opening = nil
        }
    }
}

// The default view of the opening state: a snack bar with a spinner while the channel loads, and with a retry button
// when it failed to load.
struct UnifiedSearchOpeningSnackBar: View {
    @Injected(\.images) private var images

    let options: UnifiedSearchOpeningViewOptions

    var body: some View {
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
                        UnifiedSearchDestinationView(
                            factory: factory,
                            destination: UnifiedSearchDestination(selectionInfo, isInSplitView: false)
                        )
                    )
                }
            )
            .background(
                UnifiedSearchNavigationLink(state: $selection.userNavigation) { destination in
                    LazyView(factory.makeUnifiedSearchUserDestination(options: destination))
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
