//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import Foundation
import StreamChat
import UIKit

/// The state of the content shown by the `UnifiedSearchView`.
public enum UnifiedSearchViewState: Equatable, Sendable {
    /// The search field is empty.
    case emptyQuery
    /// The results of the search text are being loaded.
    case loading
    /// At least one section has something to show.
    case results
    /// No section has results for the search text.
    case noResults
    /// The whole search request failed.
    case failed
}

/// The view model of the `UnifiedSearchView`.
@MainActor open class UnifiedSearchViewModel: ObservableObject {
    @Injected(\.chatClient) private var injectedChatClient
    /// The chat client used by the view model.
    public var chatClient: ChatClient { injectedChatClient }
    @Injected(\.utils) private var utils

    /// The object searching users, channels and messages.
    public let unifiedSearch: UnifiedSearch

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

    /// The state of the content.
    @Published public private(set) var viewState = UnifiedSearchViewState.emptyQuery

    /// The text the shown results, or the lack of them, belong to.
    @Published public private(set) var query = ""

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

    private let taskStore = UnifiedSearchTaskStore()
    var searchTask: Task<Void, Never>? { taskStore.searchTask }
    var sectionTasks: [UnifiedSearchEntity: Task<Void, Never>] { taskStore.sectionTasks }
    private var searchRequestId = 0
    private var repeatedSearchCount = 0
    private var isCappingSearchText = false
    private var didRejectSearchText = false
    private var loadMoreWithoutNewItemsCount = [UnifiedSearchEntity: Int]()
    private var requestedText = ""
    private var cancellables = Set<AnyCancellable>()

    /// Creates the view model.
    ///
    /// - Parameters:
    ///   - unifiedSearch: The object searching users, channels and messages. One is created from the chat client when `nil`.
    ///   - config: The configuration of the search. The one of `Utils` is used when `nil`.
    public init(unifiedSearch: UnifiedSearch? = nil, config: UnifiedSearchConfig? = nil) {
        self.unifiedSearch = unifiedSearch ?? InjectedValues[\.chatClient].makeUnifiedSearch()
        self.config = config ?? InjectedValues[\.utils].unifiedSearchConfig
        observeState()
    }

    deinit {
        taskStore.cancelAll()
    }

    // MARK: - Sections

    /// The sections which are requested, in the order they are shown.
    open var requestedSections: [UnifiedSearchEntity] {
        config.isUserSearchEnabled ? [.users, .channels, .messages] : [.channels, .messages]
    }

    /// The sections which have something to show, in the order they are shown.
    ///
    /// A section is shown when it has results, or when it failed and can be requested again.
    open var sections: [UnifiedSearchEntity] {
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

    /// The title of the error shown when a section failed.
    open func errorTitle(for section: UnifiedSearchEntity) -> String {
        switch section {
        case .users: return L10n.UnifiedSearch.Section.Users.Error.title
        case .channels: return L10n.UnifiedSearch.Section.Channels.Error.title
        case .messages: return L10n.UnifiedSearch.Section.Messages.Error.title
        default: return L10n.UnifiedSearch.Error.title
        }
    }

    /// The description of the error shown when a section failed.
    open func errorMessage(for section: UnifiedSearchEntity) -> String {
        let didLoadUsersAndChannels = users?.items.isEmpty == false && channels?.items.isEmpty == false
        if section == .messages, didLoadUsersAndChannels {
            return L10n.UnifiedSearch.Section.Messages.Error.message
        }
        return L10n.UnifiedSearch.Section.Error.message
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

    // MARK: - Searching

    /// Searches for the current search text.
    ///
    /// Called when the search text changes. The search is debounced by `UnifiedSearch`.
    open func search() {
        repeatedSearchCount = 0
        startSearch()
    }

    private func startSearch() {
        searchRequestId += 1
        let requestId = searchRequestId
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        requestedText = text
        reloadingSections = []
        loadingMoreSections = []
        failedLoadMoreSections = []
        loadMoreWithoutNewItemsCount = [:]
        taskStore.cancelAll()
        guard !text.isEmpty else {
            viewState = .emptyQuery
            query = ""
            taskStore.setSearchTask(
                Task { [unifiedSearch] in
                    // A newer search replaces the results itself. Clearing after it started would cancel it.
                    guard !Task.isCancelled else { return }
                    await unifiedSearch.clearResults()
                }
            )
            return
        }
        viewState = .loading
        let searchQuery = makeQuery(text: text)
        taskStore.setSearchTask(
            Task { [weak self, unifiedSearch] in
                do {
                    try await unifiedSearch.search(query: searchQuery)
                    self?.didFinishSearch(searchQuery, text: text, requestId: requestId, error: nil)
                } catch {
                    self?.didFinishSearch(searchQuery, text: text, requestId: requestId, error: error)
                }
            }
        )
    }

    /// Repeats the search after the whole request failed.
    open func retrySearch() {
        search()
    }

    /// Requests a failed section again, leaving the other sections as they are.
    public func retry(_ section: UnifiedSearchEntity) {
        guard !reloadingSections.contains(section) else { return }
        reloadingSections.insert(section)
        let requestId = searchRequestId
        taskStore.setSectionTask(
            Task { [weak self, unifiedSearch] in
                _ = try? await unifiedSearch.reload(section)
                self?.didFinishReloading(section, requestId: requestId)
            },
            for: section
        )
    }

    /// Loads the next page of results of a section.
    ///
    /// Also repeats the request after loading the next page failed.
    public func loadMore(_ section: UnifiedSearchEntity) {
        guard hasMoreItems(in: section), !loadingMoreSections.contains(section) else { return }
        loadingMoreSections.insert(section)
        failedLoadMoreSections.remove(section)
        let requestId = searchRequestId
        let limit = min(max(config.pageSize, 1), UnifiedSearchQuery.maximumLimit)
        let itemsCount = itemsCount(of: section)
        taskStore.setSectionTask(
            Task { [weak self, unifiedSearch] in
                do {
                    try await unifiedSearch.loadMore(section, limit: limit)
                    self?.didFinishLoadingMore(section, requestId: requestId, previousItemsCount: itemsCount, error: nil)
                } catch {
                    self?.didFinishLoadingMore(section, requestId: requestId, previousItemsCount: itemsCount, error: error)
                }
            },
            for: section
        )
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

    /// The channel to open, scrolled to the message, when a message result is selected.
    ///
    /// The channel is fetched when the result does not have it. `nil` is returned when it can't be fetched.
    open func channelSelectionInfo(for messageResult: UnifiedSearchMessageResult) async -> ChannelSelectionInfo? {
        let message = messageResult.message
        if let channel = messageResult.channel {
            return ChannelSelectionInfo(channel: channel, message: message, searchType: .messages)
        }
        guard let cid = message.cid else { return nil }
        let controller = chatClient.channelController(for: cid)
        if controller.channel == nil {
            await withCheckedContinuation { continuation in
                controller.synchronize { _ in
                    continuation.resume()
                }
            }
        }
        guard let channel = controller.channel else { return nil }
        return ChannelSelectionInfo(channel: channel, message: message, searchType: .messages)
    }

    /// A boolean indicating whether selecting a user result opens its destination.
    ///
    /// The current user can't be selected by default, since there is no direct message channel to open.
    open func canSelect(_ user: ChatUser) -> Bool {
        user.id != chatClient.currentUserId
    }

    /// The controller of the direct message channel to open when a user result is selected.
    ///
    /// The channel is created when the controller is synchronized, if it does not exist yet.
    /// Returns `nil` when there is no current user or when the selected user is the current user.
    open func directMessageChannelController(for user: ChatUser) -> ChatChannelController? {
        guard let currentUserId = chatClient.currentUserId, user.id != currentUserId else { return nil }
        return try? chatClient.channelController(
            createDirectMessageChannelWith: [currentUserId, user.id],
            extraData: [:]
        )
    }

    // MARK: - Private

    // Typing a space after a word does not change what is searched.
    private func searchTextDidChange() {
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text != requestedText else { return }
        search()
    }

    private func observeState() {
        let state = unifiedSearch.state
        users = state.users
        channels = state.channels
        messages = state.messages
        state.$users
            .sink { [weak self] in
                self?.users = $0
                self?.updateResultsState()
            }
            .store(in: &cancellables)
        state.$channels
            .sink { [weak self] in
                self?.channels = $0
                self?.updateResultsState()
            }
            .store(in: &cancellables)
        state.$messages
            .sink { [weak self] in
                self?.messages = $0
                self?.updateResultsState()
            }
            .store(in: &cancellables)
    }

    // A search which was superseded returns without throwing, with results which are not the ones
    // of its text. Only the last search decides the state, and only when the state is the one of its query:
    // an earlier search or clear can reach `UnifiedSearch` after it, in which case it is repeated.
    private func didFinishSearch(_ searchQuery: UnifiedSearchQuery, text: String, requestId: Int, error: Error?) {
        guard requestId == searchRequestId else { return }
        if let error {
            guard !(error is CancellationError) else { return }
            query = text
            viewState = .failed
            return
        }
        if unifiedSearch.state.query != searchQuery, repeatedSearchCount < Self.maximumRepeatedSearchCount {
            repeatedSearchCount += 1
            startSearch()
            return
        }
        query = text
        if allRequestedSectionsFailed {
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
        if let error {
            if !(error is CancellationError) {
                failedLoadMoreSections.insert(section)
            }
            return
        }
        guard itemsCount(of: section) == previousItemsCount, hasMoreItems(in: section) else {
            loadMoreWithoutNewItemsCount[section] = 0
            return
        }
        let count = loadMoreWithoutNewItemsCount[section, default: 0]
        guard count < Self.maximumLoadMoreWithoutNewItemsCount else {
            // The section still has more results, so the next page is left for the user to request.
            failedLoadMoreSections.insert(section)
            return
        }
        loadMoreWithoutNewItemsCount[section] = count + 1
        loadMore(section)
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

    private static let maximumRepeatedSearchCount = 2
    private static let maximumLoadMoreWithoutNewItemsCount = 3
}

private final class UnifiedSearchTaskStore: @unchecked Sendable {
    private let lock = NSLock()
    private var _searchTask: Task<Void, Never>?
    private var _sectionTasks = [UnifiedSearchEntity: Task<Void, Never>]()

    var searchTask: Task<Void, Never>? {
        lock.lock()
        defer { lock.unlock() }
        return _searchTask
    }

    var sectionTasks: [UnifiedSearchEntity: Task<Void, Never>] {
        lock.lock()
        defer { lock.unlock() }
        return _sectionTasks
    }

    func setSearchTask(_ task: Task<Void, Never>) {
        let previous: Task<Void, Never>?
        lock.lock()
        previous = _searchTask
        _searchTask = task
        lock.unlock()
        previous?.cancel()
    }

    func setSectionTask(_ task: Task<Void, Never>, for section: UnifiedSearchEntity) {
        let previous: Task<Void, Never>?
        lock.lock()
        previous = _sectionTasks[section]
        _sectionTasks[section] = task
        lock.unlock()
        previous?.cancel()
    }

    func cancelAll() {
        let searchTask: Task<Void, Never>?
        let sectionTasks: [Task<Void, Never>]
        lock.lock()
        searchTask = _searchTask
        _searchTask = nil
        sectionTasks = Array(_sectionTasks.values)
        _sectionTasks.removeAll()
        lock.unlock()
        searchTask?.cancel()
        sectionTasks.forEach { $0.cancel() }
    }
}
