//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import Foundation
import StreamChat
import UIKit

/// The state of the built-in sections of the unified search.
///
/// The screen reads `UnifiedSearchViewModel.isEmptyQuery`, `isLoading`, `isFailed` and `isEmpty`, which combine this
/// state with `hasCustomSectionResults` and `isLoadingCustomSections`.
///
/// More states may be added in later versions, so compare with the constants, such as `viewState == .loading`, instead
/// of assuming these are all of them.
public struct UnifiedSearchViewState: Hashable, Sendable, CustomStringConvertible {
    /// The name of the state.
    public let rawValue: String

    init(rawValue: String) {
        self.rawValue = rawValue
    }

    public var description: String {
        rawValue
    }
}

public extension UnifiedSearchViewState {
    /// The search field is empty.
    static let emptyQuery = Self(rawValue: "emptyQuery")
    /// The results of the search text are being loaded.
    static let loading = Self(rawValue: "loading")
    /// At least one section has something to show.
    static let results = Self(rawValue: "results")
    /// No section has results for the search text.
    static let noResults = Self(rawValue: "noResults")
    /// The whole search request failed.
    static let failed = Self(rawValue: "failed")
}

/// The view model of the `UnifiedSearchView`.
@MainActor open class UnifiedSearchViewModel: ObservableObject {
    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    /// The controller searching users, channels and messages.
    public let controller: ChatUnifiedSearchController

    /// The configuration of the search.
    public let config: UnifiedSearchConfig

    /// The text of the search field. Changing it starts a search.
    ///
    /// The text is capped at `UnifiedSearchQuery.maximumTextLength` Unicode scalars.
    @Published public var searchText = "" {
        didSet {
            guard !isCappingSearchText else { return }
            let cappedText = Self.cappedSearchText(searchText)
            if cappedText != searchText {
                didRejectSearchText = true
                isCappingSearchText = true
                searchText = cappedText
                isCappingSearchText = false
                announceSearchTextLimit()
            } else if searchText != oldValue {
                didRejectSearchText = false
            }
            if searchText != oldValue {
                searchTextDidChange()
            }
        }
    }

    /// The state of the built-in sections.
    ///
    /// The screen reads `isEmptyQuery`, `isLoading`, `isFailed` and `isEmpty`, which combine this state with
    /// `hasCustomSectionResults` and `isLoadingCustomSections`.
    @Published public private(set) var viewState = UnifiedSearchViewState.emptyQuery {
        didSet { updateScreenState() }
    }

    /// The text the shown results, or the lack of them, belong to.
    @Published public private(set) var query = ""

    /// True when the search field is empty.
    ///
    /// `hasCustomSectionResults` and `isLoadingCustomSections` are ignored, so an empty field stays the empty-query screen.
    @Published public private(set) var isEmptyQuery = true

    /// True when nothing is ready to show yet.
    ///
    /// True while the built-in request is in flight, and while `isLoadingCustomSections` is true, unless
    /// `hasCustomSectionResults` is true or the built-in sections already have something to show. The loading screen
    /// stays up when the built-in sections come back empty or failed while the custom sections are still loading, so the
    /// no-results and error screens do not flash.
    @Published public private(set) var isLoading = false

    /// True when the built-in request failed and the custom sections have nothing to show.
    @Published public private(set) var isFailed = false

    /// True when the built-in sections and the custom sections have nothing to show.
    @Published public private(set) var isEmpty = false

    /// True when the sections above or below the built-in sections have rows for the current search.
    ///
    /// When true, the screen shows the results list even if the built-in sections are empty, still loading, or failed.
    /// `search()` sets it to false for each new search, so set it after calling `super.search()` in a subclass, or
    /// when the rows of the custom sections arrive.
    @Published public var hasCustomSectionResults = false {
        didSet { updateScreenState() }
    }

    /// True when the sections above or below the built-in sections are still loading.
    ///
    /// While this is true and `hasCustomSectionResults` is false, the loading screen stays up after the built-in sections
    /// come back empty or failed. `search()` sets it to false for each new search, so set it after calling
    /// `super.search()` in a subclass.
    @Published public var isLoadingCustomSections = false {
        didSet { updateScreenState() }
    }

    /// The users section, `nil` when users were not requested.
    @Published public private(set) var users: UnifiedSearchSection<ChatUser>?

    /// The channels section.
    @Published public private(set) var channels: UnifiedSearchSection<ChatChannel>?

    /// The messages section.
    @Published public private(set) var messages: UnifiedSearchSection<UnifiedSearchMessageResult>?

    /// The failed sections which are being requested again.
    @Published public private(set) var reloadingSections = Set<UnifiedSearchEntity>()

    /// The sections which are loading their next page of results.
    @Published public private(set) var loadingMoreSections = Set<UnifiedSearchEntity>()

    /// The sections whose next page of results failed to load.
    @Published public private(set) var failedLoadMoreSections = Set<UnifiedSearchEntity>()

    /// The text of the snack bar shown when the next page of a section failed to load. `nil` hides it.
    @Published public var snackBarText: String?

    enum Opening {
        case loading
        case failed(retry: @MainActor () -> Void)
    }

    @Published var opening: Opening?
    private var openingTask: Task<Void, Never>?
    private var openingOwner: UUID?

    /// The state of opening a selected result whose channel wasn't loaded yet. `nil` when no result is opening.
    public var openingState: UnifiedSearchOpeningState? {
        switch opening {
        case .loading: .loading
        case .failed: .failed
        case nil: nil
        }
    }

    /// Loads the channel of the last selected result again, and opens it once loaded. `nil` while it loads.
    public var onRetryOpening: (@MainActor () -> Void)? {
        guard case let .failed(retry) = opening else { return nil }
        return retry
    }

    /// Hides the opening view.
    public func dismissOpening() {
        opening = nil
    }

    func dismissOpening(if state: UnifiedSearchOpeningState) {
        guard openingState == state else { return }
        opening = nil
    }

    func startOpening(owner: UUID, task: Task<Void, Never>? = nil, opening: Opening?) {
        openingTask?.cancel()
        openingOwner = owner
        openingTask = task
        self.opening = opening
    }

    func setOpening(_ opening: Opening?, for owner: UUID) {
        guard openingOwner == owner else { return }
        self.opening = opening
    }

    func cancelOpening(for owner: UUID? = nil) {
        if let owner, openingOwner != owner { return }
        openingTask?.cancel()
        openingTask = nil
        openingOwner = nil
        opening = nil
    }

    var isShowingSnackBar: Bool {
        snackBarText != nil
    }

    var isConnected: Bool {
        chatClient.connectionStatus == .connected
    }

    private var searchRequestId = 0
    private var isCappingSearchText = false
    private var didRejectSearchText = false
    private var loadMoreWithoutNewItemsCount = [UnifiedSearchEntity: Int]()
    private(set) var requestedText = ""
    private var cancellables = Set<AnyCancellable>()

    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - controller: The controller searching users, channels and messages. One is created from the chat client when `nil`.
    ///   - config: The configuration of the search. The one of `Utils` is used when `nil`.
    public init(controller: ChatUnifiedSearchController? = nil, config: UnifiedSearchConfig? = nil) {
        self.controller = controller ?? InjectedValues[\.chatClient].unifiedSearchController()
        self.config = config ?? InjectedValues[\.utils].unifiedSearchConfig
        observeResults()
    }

    // MARK: - Sections

    /// The sections which are requested, in the order they are shown, from `UnifiedSearchConfig.sections`.
    public var requestedSections: [UnifiedSearchEntity] {
        var seen = Set<UnifiedSearchEntity>()
        let sections = config.sections.filter {
            UnifiedSearchConfig.supportedSections.contains($0) && seen.insert($0).inserted
        }
        return sections.isEmpty ? UnifiedSearchConfig.defaultSections : sections
    }

    /// The sections which have something to show, in the order they are shown.
    ///
    /// A section is shown when it has results, or when it failed for a reason other than being unsupported.
    public var sections: [UnifiedSearchEntity] {
        requestedSections.filter(isSectionVisible)
    }

    /// A boolean indicating whether the search text reached the maximum length, or the last input was rejected
    /// because it would exceed it.
    public var isSearchTextAtLimit: Bool {
        didRejectSearchText || searchText.unicodeScalars.count >= UnifiedSearchQuery.maximumTextLength
    }

    /// The error of a section which failed and has no results to show.
    open func error(for section: UnifiedSearchEntity) -> UnifiedSearchSectionError? {
        guard itemsCount(of: section) == 0 else { return nil }
        switch section {
        case .users: return users?.error
        case .channels: return channels?.error
        case .messages: return messages?.error
        default: return nil
        }
    }

    /// A boolean indicating whether a section has more results to load.
    open func hasMoreItems(in section: UnifiedSearchEntity) -> Bool {
        switch section {
        case .users: return users?.hasMoreItems == true
        case .channels: return channels?.hasMoreItems == true
        case .messages: return messages?.hasMoreItems == true
        default: return false
        }
    }

    /// A boolean indicating whether a section shows "See all", which is when it has more results than it previews.
    open func showsSeeAll(for section: UnifiedSearchEntity) -> Bool {
        guard error(for: section) == nil else { return false }
        return hasMoreItems(in: section) || itemsCount(of: section) > config.previewItemsCount
    }

    /// The text of the snack bar shown when the next page of a section failed to load.
    open func loadMoreErrorText(for section: UnifiedSearchEntity) -> String {
        L10n.UnifiedSearch.LoadMore.error
    }

    /// The errors of the requested sections which failed and have no results to show.
    public var sectionErrors: [UnifiedSearchEntity: UnifiedSearchSectionError] {
        requestedSections.reduce(into: [:]) { errors, section in
            errors[section] = error(for: section)
        }
    }

    /// The title of the error shown when a section failed.
    open func errorTitle(for section: UnifiedSearchEntity, error: UnifiedSearchSectionError) -> String {
        switch section {
        case .users: return L10n.UnifiedSearch.Section.Users.Error.title
        case .channels: return L10n.UnifiedSearch.Section.Channels.Error.title
        case .messages: return L10n.UnifiedSearch.Section.Messages.Error.title
        default: return L10n.UnifiedSearch.Error.title
        }
    }

    /// The description of the error shown when a section failed. `nil` shows no description.
    open func errorMessage(for section: UnifiedSearchEntity, error: UnifiedSearchSectionError) -> String? {
        L10n.UnifiedSearch.Section.Error.message
    }

    /// The title of a section.
    open func title(for section: UnifiedSearchEntity) -> String {
        switch section {
        case .users: return L10n.UnifiedSearch.Section.Users.title
        case .channels: return L10n.UnifiedSearch.Section.Channels.title
        case .messages: return L10n.UnifiedSearch.Section.Messages.title
        default: return section.rawValue
        }
    }

    /// The name of a channel result.
    open func name(for channel: ChatChannel) -> String {
        utils.channelNameFormatter.format(channel: channel, forCurrentUserId: chatClient.currentUserId) ?? ""
    }

    /// The handle shown below the name of a user result. The id of the user, prefixed with "@", by default.
    open func handle(for user: ChatUser) -> String {
        "@\(user.id)"
    }

    // MARK: - Searching

    /// Searches for the current search text.
    ///
    /// Called when the search text changes. The search is debounced by `ChatUnifiedSearchController`.
    /// It sets `hasCustomSectionResults` and `isLoadingCustomSections` to false first.
    open func search() {
        cancelOpening()
        hasCustomSectionResults = false
        isLoadingCustomSections = false
        searchRequestId += 1
        let requestId = searchRequestId
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        requestedText = text
        reloadingSections = []
        loadingMoreSections = []
        failedLoadMoreSections = []
        loadMoreWithoutNewItemsCount = [:]
        guard !text.isEmpty else {
            viewState = .emptyQuery
            query = ""
            controller.clearResults()
            return
        }
        viewState = .loading
        controller.search(query: makeQuery(text: text)) { [weak self] result in
            self?.didFinishSearch(text: text, requestId: requestId, error: result.error)
        }
    }

    /// Repeats the search after the whole request failed.
    open func retrySearch() {
        search()
    }

    /// Requests a failed section again, leaving the other sections as they are.
    open func retry(_ section: UnifiedSearchEntity) {
        guard !reloadingSections.contains(section) else { return }
        reloadingSections.insert(section)
        let requestId = searchRequestId
        controller.reload(section) { [weak self] _ in
            self?.didFinishReloading(section, requestId: requestId)
        }
    }

    /// Loads the next page of results of a section.
    ///
    /// Also repeats the request after loading the next page failed.
    open func loadMore(_ section: UnifiedSearchEntity) {
        guard hasMoreItems(in: section), !loadingMoreSections.contains(section) else { return }
        loadingMoreSections.insert(section)
        failedLoadMoreSections.remove(section)
        let requestId = searchRequestId
        let limit = min(max(config.pageSize, 1), UnifiedSearchQuery.maximumLimit)
        let itemsCount = itemsCount(of: section)
        controller.loadMore(section, limit: limit) { [weak self] result in
            self?.didFinishLoadingMore(
                section,
                requestId: requestId,
                previousItemsCount: itemsCount,
                error: result.error
            )
        }
    }

    /// Creates the query sent for a search text.
    open func makeQuery(text: String) -> UnifiedSearchQuery {
        UnifiedSearchQuery(
            text: text,
            entities: Set(requestedSections),
            matchesChannelMemberNames: config.matchesChannelMemberNames,
            includesMessageChannelMembers: config.includesMessageChannelMembers
        )
    }

    // MARK: - Selection

    /// The channel to open when a channel result is selected.
    open func channelSelectionInfo(for channel: ChatChannel) -> ChannelSelectionInfo {
        ChannelSelectionInfo(channel: channel, message: nil, searchType: .channels)
    }

    func channelSelectionInfoIfLoaded(for channel: ChatChannel) -> ChannelSelectionInfo? {
        guard channelController(for: channel.cid).channel != nil else { return nil }
        return channelSelectionInfo(for: channel)
    }

    func loadedChannelSelectionInfo(for channel: ChatChannel) async -> ChannelSelectionInfo? {
        guard await loadedChannel(of: channelController(for: channel.cid)) != nil else { return nil }
        return channelSelectionInfo(for: channel)
    }

    private func channelController(for cid: ChannelId) -> ChatChannelController {
        InjectedValues[\.utils].channelControllerFactory.makeChannelController(for: cid)
    }

    /// The channel to open, scrolled to the message, when a message result is selected.
    ///
    /// The channel is fetched when the result does not have it. When `UnifiedSearchConfig.opensThreadRepliesDirectly`
    /// is true and the message is a thread reply, both the channel and parent message are fetched if not stored yet.
    /// `nil` is returned when they can't be fetched.
    open func channelSelectionInfo(for messageResult: UnifiedSearchMessageResult) async -> ChannelSelectionInfo? {
        let message = messageResult.message
        if let parentMessageId = message.parentMessageId, config.opensThreadRepliesDirectly {
            guard let cid = messageResult.channel?.cid ?? message.cid else { return nil }
            let controller = channelController(for: cid)
            guard let channel = await loadedChannel(of: controller),
                  await loadedMessage(id: parentMessageId, in: controller) != nil else {
                return nil
            }
            return ChannelSelectionInfo(
                channel: channel,
                message: message,
                searchType: .messages,
                threadReplyNavigation: .threadDirectly
            )
        }
        if let channel = messageResult.channel {
            return ChannelSelectionInfo(channel: channel, message: message, searchType: .messages)
        }
        guard let cid = message.cid,
              let channel = await loadedChannel(of: channelController(for: cid)) else { return nil }
        return ChannelSelectionInfo(channel: channel, message: message, searchType: .messages)
    }

    /// A boolean indicating whether selecting a user result opens its destination.
    ///
    /// The current user can't be selected by default, since there is no direct message channel to open.
    open func canSelect(_ user: ChatUser) -> Bool {
        user.id != chatClient.currentUserId
    }

    /// A Boolean value indicating whether direct message channels opened from user search results
    /// wait to be created on the backend until the first message is sent. Defaults to `true`.
    public var createsDirectMessageChannelOnFirstMessage = true

    /// The controller of the direct message channel to open when a user result is selected.
    ///
    /// Returns the controller of the stored channel when one exists, so it opens immediately. Otherwise returns a
    /// direct message channel controller configured with ``createsDirectMessageChannelOnFirstMessage``. Returns `nil`
    /// when there is no current user or when the selected user is the current user.
    open func directMessageChannelController(for user: ChatUser) -> ChatChannelController? {
        guard user.id != chatClient.currentUserId else { return nil }
        if let channel = controller.dataStore.directMessageChannel(with: user.id) {
            return chatClient.channelController(for: channel.cid)
        }
        return chatClient.directMessageChannelController(
            with: user.id,
            createsChannelOnFirstMessage: createsDirectMessageChannelOnFirstMessage
        )
    }

    func immediateUserDestination(for user: ChatUser) -> UnifiedSearchUserDestinationOptions? {
        guard canSelect(user),
              let channelController = directMessageChannelController(for: user) else { return nil }
        if channelController.channel != nil || channelController.createsChannelOnFirstMessage {
            return UnifiedSearchUserDestinationOptions(user: user, channelController: channelController)
        }
        return nil
    }

    func storedUserDestination(for user: ChatUser) -> UnifiedSearchUserDestinationOptions? {
        guard canSelect(user),
              controller.dataStore.directMessageChannel(with: user.id) != nil,
              let channelController = directMessageChannelController(for: user) else { return nil }
        return UnifiedSearchUserDestinationOptions(user: user, channelController: channelController)
    }

    func loadUserDestination(for user: ChatUser) async -> UnifiedSearchUserDestinationOptions? {
        if let destination = immediateUserDestination(for: user) { return destination }
        guard let channelController = directMessageChannelController(for: user),
              await loadedChannel(of: channelController) != nil else { return nil }
        return UnifiedSearchUserDestinationOptions(user: user, channelController: channelController)
    }

    // MARK: - Private

    private func loadedChannel(of controller: ChatChannelController) async -> ChatChannel? {
        if controller.channel == nil {
            await withCheckedContinuation { continuation in
                controller.synchronize { _ in
                    continuation.resume()
                }
            }
        }
        return controller.channel
    }

    private func loadedMessage(id: MessageId, in channelController: ChatChannelController) async -> ChatMessage? {
        if let message = channelController.dataStore.message(id: id) {
            return message
        }
        guard let cid = channelController.cid else { return nil }
        let messageController = channelController.client.messageController(cid: cid, messageId: id)
        await withCheckedContinuation { continuation in
            messageController.synchronize { _ in
                continuation.resume()
            }
        }
        return messageController.dataStore.message(id: id)
    }

    // Typing a space after a word does not change what is searched.
    private func searchTextDidChange() {
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text != requestedText else { return }
        search()
    }

    private func observeResults() {
        setResults(controller.results)
        controller.resultsChangesPublisher
            .sink { [weak self] results in
                MainActor.assumeIsolated {
                    self?.setResults(results)
                    self?.updateResultsState()
                }
            }
            .store(in: &cancellables)
    }

    private func setResults(_ results: UnifiedSearchResults) {
        users = results.users
        channels = results.channels
        messages = results.messages
    }

    private func didFinishSearch(text: String, requestId: Int, error: Error?) {
        guard requestId == searchRequestId else { return }
        query = text
        if error != nil || allRequestedSectionsFailed {
            viewState = .failed
        } else {
            viewState = sections.isEmpty ? .noResults : .results
        }
    }

    private var allRequestedSectionsFailed: Bool {
        !requestedSections.isEmpty
            && requestedSections.allSatisfy { error(for: $0) != nil }
            && requestedSections.contains { error(for: $0)?.code != .unsupported }
    }

    private func didFinishReloading(_ section: UnifiedSearchEntity, requestId: Int) {
        guard requestId == searchRequestId else { return }
        reloadingSections.remove(section)
        updateResultsState()
    }

    // The row which loads the next page only asks for it when it appears. A page which adds no items, for example
    // one with only duplicates, leaves that row in place, so the next page is requested here.
    private func didFinishLoadingMore(
        _ section: UnifiedSearchEntity,
        requestId: Int,
        previousItemsCount: Int,
        error: Error?
    ) {
        guard requestId == searchRequestId else { return }
        loadingMoreSections.remove(section)
        if error != nil {
            failedLoadMoreSections.insert(section)
            snackBarText = loadMoreErrorText(for: section)
            return
        }
        guard itemsCount(of: section) == previousItemsCount, hasMoreItems(in: section) else {
            loadMoreWithoutNewItemsCount[section] = 0
            return
        }
        let count = loadMoreWithoutNewItemsCount[section, default: 0]
        guard count < Self.maximumLoadMoreWithoutNewItemsCount else {
            // The section still has more results, so the next page is left for the user to request with Try again.
            failedLoadMoreSections.insert(section)
            return
        }
        loadMoreWithoutNewItemsCount[section] = count + 1
        loadMore(section)
    }

    private enum Screen {
        case emptyQuery
        case loading
        case failed
        case empty
        case results
    }

    private func updateScreenState() {
        // Custom sections are skipped for an empty field, and their rows replace a built-in section that is
        // still loading, empty, or failed. Built-in results stay on screen while the custom sections load.
        let customSectionsScreen: Screen? = if hasCustomSectionResults {
            .results
        } else if isLoadingCustomSections {
            .loading
        } else {
            nil
        }
        let screen: Screen = switch viewState {
        case .emptyQuery:
            .emptyQuery
        case .results:
            .results
        case .loading:
            customSectionsScreen ?? .loading
        case .failed:
            customSectionsScreen ?? .failed
        case .noResults:
            customSectionsScreen ?? .empty
        default:
            customSectionsScreen ?? .results
        }
        let isEmptyQuery = screen == .emptyQuery
        let isLoading = screen == .loading
        let isFailed = screen == .failed
        let isEmpty = screen == .empty
        if self.isEmptyQuery != isEmptyQuery { self.isEmptyQuery = isEmptyQuery }
        if self.isLoading != isLoading { self.isLoading = isLoading }
        if self.isFailed != isFailed { self.isFailed = isFailed }
        if self.isEmpty != isEmpty { self.isEmpty = isEmpty }
    }

    private func updateResultsState() {
        guard viewState == .results || viewState == .noResults else { return }
        let newState: UnifiedSearchViewState = sections.isEmpty ? .noResults : .results
        if newState != viewState {
            viewState = newState
        }
    }

    private func isSectionVisible(_ section: UnifiedSearchEntity) -> Bool {
        if itemsCount(of: section) > 0 {
            return true
        }
        guard let error = error(for: section) else { return false }
        return error.code != .unsupported
    }

    func itemsCount(of section: UnifiedSearchEntity) -> Int {
        switch section {
        case .users: return users?.items.count ?? 0
        case .channels: return channels?.items.count ?? 0
        case .messages: return messages?.items.count ?? 0
        default: return 0
        }
    }

    // Whole characters are kept, so the text never ends in half of an emoji.
    static func cappedSearchText(_ text: String) -> String {
        var scalarsCount = 0
        var endIndex = text.startIndex
        for index in text.indices {
            scalarsCount += text[index].unicodeScalars.count
            guard scalarsCount <= UnifiedSearchQuery.maximumTextLength else {
                return String(text[..<endIndex])
            }
            endIndex = text.index(after: index)
        }
        return text
    }

    private func announceSearchTextLimit() {
        UIAccessibility.post(
            notification: .announcement,
            argument: L10n.UnifiedSearch.LimitNotice.title(UnifiedSearchQuery.maximumTextLength)
        )
    }

    private static let maximumLoadMoreWithoutNewItemsCount = 3
}

private extension Result {
    var error: Failure? {
        guard case let .failure(error) = self else { return nil }
        return error
    }
}
