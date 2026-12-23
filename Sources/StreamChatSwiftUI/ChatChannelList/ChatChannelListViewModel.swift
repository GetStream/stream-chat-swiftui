//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import Foundation
import StreamChat
import SwiftUI
import UIKit

/// View model for the `ChatChannelListView`.
@MainActor open class ChatChannelListViewModel: ObservableObject, ChatChannelListControllerDelegate, ChatChannelSearchControllerDelegate, ChatMessageSearchControllerDelegate {
    /// Context provided dependencies.
    @Injected(\.chatClient) private var chatClient
    @Injected(\.images) private var images
    @Injected(\.utils) private var utils

    /// Context provided utils.
    internal lazy var channelNameFormatter = utils.channelNameFormatter

    /// The maximum number of images that combine to form a single avatar
    private let maxNumberOfImagesInCombinedAvatar = 4

    private var controller: ChatChannelListController?

    /// Used when screen is shown from a deeplink.
    private var selectedChannelId: String?
    
    private var timer: Timer?

    /// Controls loading the channels.
    public private(set) var loadingNextChannels: Bool = false

    /// True, if channel updates were skipped and are applied when selectedChannel is set to nil
    private var skippedChannelUpdates = false

    /// Tracks whether the channel list and selected channel are simultaneously visible.
    private var isSplitViewActive = isIPad

    /// True until the initial split-view selection has been applied.
    private var shouldPreselectChannel = isIPad
    
    /// True, if channel updates can be skipped for optimizing view refreshes while showing message list.
    ///
    /// - Important: Only meant for stacked navigation view style.
    private var canSkipChannelUpdates: Bool {
        guard !isSplitViewActive || !utils.messageListConfig.iPadSplitViewEnabled else { return false }
        guard selectedChannel != nil || !searchText.isEmpty else { return false }
        return true
    }
    
    /// Index of the selected channel.
    private var selectedChannelIndex: Int?
    
    /// When set, scrolls to the specified channel id (if it exists).
    @Published public var scrolledChannelId: String?

    /// Published variables.
    @Published public var channels = [ChatChannel]()

    @Published public var selectedChannel: ChannelSelectionInfo? {
        willSet {
            hideTabBar = newValue != nil
            if newValue != nil {
                shouldPreselectChannel = false
            }
            // A channel or a message opened from the search goes away with its channel. A user is shown without one.
            if let unifiedSearchDestination, newValue != nil || !unifiedSearchDestination.isUser {
                self.unifiedSearchDestination = nil
            }
            if selectedChannel != nil && newValue == nil {
                // pop happened, apply the queued changes.
                if skippedChannelUpdates {
                    skippedChannelUpdates = false
                    // Applying them synchronously can remove the row (e.g. after leaving the channel)
                    // while SwiftUI is still dismissing its `NavigationLink`, which crashes.
                    DispatchQueue.main.async { [weak self] in
                        self?.updateChannels()
                    }
                }
            }
            if newValue == nil {
                selectedChannelIndex = nil
            } else if utils.messageListConfig.updateChannelsFromMessageList {
                selectedChannelIndex = channels.firstIndex(where: { channel in
                    channel.cid.rawValue == newValue?.channel.cid.rawValue
                })
            }
        }
    }

    @Published public var swipedChannelId: String?
    @Published public var channelAlertType: ChannelAlertType? {
        didSet {
            if channelAlertType != nil {
                alertShown = true
            }
        }
    }

    @Published public var channelPopupType: ChannelPopupType? {
        didSet {
            if channelPopupType != nil {
                channelPopupShown = true
            } else {
                channelPopupShown = false
            }
        }
    }

    @Published public var alertShown = false
    @Published public var loading = false
    @Published public var channelPopupShown = false {
        didSet {
            if !channelPopupShown {
                swipedChannelId = nil
            }
        }
    }

    /// The type for search results.
    ///
    /// Setting a new value will reload search results.
    @Published public var searchType: ChannelListSearchType {
        didSet {
            guard searchType != oldValue else { return }
            performSearch()
        }
    }
    
    /// The channel search controller which should be created only by ``performChannelSearch()``.
    public var channelSearchController: ChatChannelSearchController?

    /// The channel list controller previously used for channel search.
    @available(*, deprecated, renamed: "channelSearchController", message: "Channel search now uses ChatChannelSearchController instead of replacing a ChatChannelListController.")
    public var channelListSearchController: ChatChannelListController? {
        get { nil }
        set { _ = newValue }
    }

    /// The message search controller which should be created only by ``performMessageSearch()``.
    public var messageSearchController: ChatMessageSearchController?

    /// Sort order for message search results. When set (e.g. from the channel list's sort), it is passed to the search API.
    /// When `nil`, the controller uses its default (newest first).
    public var messageSearchSort: [Sorting<MessageSearchSortingKey>]?

    /// Serial queue used to process the search results.
    private let queue = DispatchQueue(label: "com.getstream.stream-chat-swiftui.ChatChannelListViewModel")

    @Published public var loadingSearchResults = false
    @Published public var searchResults = [ChannelSelectionInfo]()
    @Published var hideTabBar = false
    // What the unified search opened in the detail column of the split view.
    @Published var unifiedSearchDestination: UnifiedSearchDestination?
    @Published public var searchText = "" {
        didSet {
            if searchText != oldValue {
                performSearch()
            }
        }
    }

    public var isSearching: Bool {
        !searchText.isEmpty
    }

    @Published var isUnifiedSearchPresented = false
    
    /// Creates a view model for the `ChatChannelListView`.
    ///
    /// - Parameters:
    ///   - channelListController: A controller providing the list of channels. If nil, a controller with default `ChannelListQuery` is created.
    ///   - selectedChannelId: The id of a channel to select. If the channel is not part of the channel list query, no channel is selected.
    ///   Consider using ``ChatChannelScreen`` for presenting channels what might not be part of the initial page of channels.
    ///   - searchType: The type of data the channel list should perform a search.
    public init(
        channelListController: ChatChannelListController? = nil,
        selectedChannelId: String? = nil,
        searchType: ChannelListSearchType = .channels
    ) {
        self.searchType = searchType
        self.selectedChannelId = selectedChannelId
        // Recompute channel avatars on a fresh channel list load. Afterwards
        // they are cached so they stay consistent while the list is shown.
        utils.channelPlaceholderAvatarUsersCache.clear()
        if let channelListController = channelListController {
            controller = channelListController
        } else {
            makeDefaultChannelListController()
        }
        setupChannelListController()
        observeChannelDismiss()
        observeHideTabBar()
    }

    /// Returns the name for the specified channel.
    ///
    /// - Parameter channel: the channel whose display name is asked for.
    /// - Returns: `String` with the channel name.
    public func name(forChannel channel: ChatChannel) -> String {
        channelNameFormatter.format(
            channel: channel,
            forCurrentUserId: chatClient.currentUserId
        ) ?? ""
    }

    /// Checks if there are new channels to be loaded.
    ///
    /// - Parameter index: the currently displayed index.
    public func checkForChannels(index: Int) {
        handleChannelAppearance()

        if index < (controller?.channels.count ?? 0) - 15 {
            return
        }

        if !loadingNextChannels {
            loadingNextChannels = true
            controller?.loadNextChannels { [weak self] _ in
                guard let self = self else { return }
                self.loadingNextChannels = false
            }
        }
    }
    
    /// Opens the chat channel destination with the provided channel id.
    ///
    /// - Parameter channelId: the id of the channel that will be shown.
    public func openChannel(with channelId: ChannelId) {
        func loadUntilFound() {
            guard let controller else { return }
            if let channel = controller.channels.first(where: { $0.id == channelId.rawValue }) {
                log.debug("Showing channel with id \(channelId)")
                scrollToAndOpen(channel: channel)
                return
            }

            // Stop if there are no more channels to load
            if controller.hasLoadedAllPreviousChannels {
                scrolledChannelId = nil
                return
            }

            controller.loadNextChannels { [weak self] error in
                if error != nil {
                    self?.scrolledChannelId = nil
                    return
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    loadUntilFound()
                }
            }
        }
        
        if isSearching {
            searchText = ""
        }
        isUnifiedSearchPresented = false
        
        if selectedChannel != nil {
            selectedChannel = nil
        }

        loadUntilFound()
    }

    public func loadAdditionalSearchResults(index: Int) {
        switch searchType {
        case .channels:
            loadAdditionalChannelSearchResults(index: index)
        case .messages:
            loadAdditionalMessageSearchResults(index: index)
        default:
            break
        }
    }

    public func onDeleteTapped(channel: ChatChannel) {
        setChannelAlertType(.deleteChannel(channel))
    }
    
    public func onMuteTapped(channel: ChatChannel) {
        setChannelAlertType(.muteChannel(channel))
    }

    public func onMoreTapped(channel: ChatChannel) {
        channelPopupType = .moreActions(channel)
    }

    public func delete(channel: ChatChannel) {
        let controller = chatClient.channelController(
            for: .init(type: channel.type, id: channel.cid.id)
        )

        controller.deleteChannel { [weak self] error in
            if error != nil {
                // handle error
                self?.setChannelAlertType(.error)
            }
        }
    }

    public func mute(channel: ChatChannel) {
        let controller = chatClient.channelController(
            for: .init(type: channel.type, id: channel.cid.id)
        )

        if channel.isMuted {
            controller.unmuteChannel { [weak self] error in
                if error != nil {
                    self?.setChannelAlertType(.error)
                }
            }
        } else {
            controller.muteChannel { [weak self] error in
                if error != nil {
                    self?.setChannelAlertType(.error)
                }
            }
        }
        swipedChannelId = nil
    }

    open func showErrorPopup(_ error: Error?) {
        setChannelAlertType(.error)
    }
    
    open func setChannelAlertType(_ channelAlertType: ChannelAlertType) {
        self.channelAlertType = channelAlertType
    }

    // MARK: - ChatChannelListControllerDelegate

    public func controller(
        _ controller: ChatChannelListController,
        didChangeChannels changes: [ListChange<ChatChannel>]
    ) {
        if controller === self.controller {
            handleChannelListChanges(controller)
        }
    }

    open func controller(
        _ controller: ChatChannelListController,
        shouldAddNewChannelToList channel: ChatChannel
    ) -> Bool {
        channel.membership != nil
    }

    open func controller(
        _ controller: ChatChannelListController,
        shouldListUpdatedChannel channel: ChatChannel
    ) -> Bool {
        channel.membership != nil
    }

    func checkTabBarAppearance() {
        guard #available(iOS 15, *) else { return }
        if hideTabBar != false {
            hideTabBar = false
        }
    }
    
    public func preselectChannelIfNeeded() {
        guard shouldPreselectChannel,
              isSplitViewActive,
              utils.messageListConfig.iPadSplitViewEnabled,
              let channel = channels.first else { return }
        selectedChannel = channel.channelSelectionInfo
    }

    func setSplitViewActive(_ isActive: Bool) {
        if !isActive {
            shouldPreselectChannel = false
        } else if !isSplitViewActive {
            shouldPreselectChannel = selectedChannel == nil
        }
        isSplitViewActive = isActive
        utils.openChannelUnreadState.isSplitViewActive = isActive
        if isActive && skippedChannelUpdates {
            skippedChannelUpdates = false
            updateChannels()
        } else {
            preselectChannelIfNeeded()
        }
    }
    
    // MARK: - ChatChannelSearchControllerDelegate

    public func controller(_ controller: ChatChannelSearchController, didChangeChannels changes: [ListChange<ChatChannel>]) {
        updateChannelSearchResults()
    }

    // MARK: - ChatMessageSearchControllerDelegate
    
    public func controller(_ controller: ChatMessageSearchController, didChangeMessages changes: [ListChange<ChatMessage>]) {
        updateMessageSearchResults()
    }

    // MARK: - private

    private func handleChannelListChanges(_ controller: ChatChannelListController) {
        if canSkipChannelUpdates {
            skippedChannelUpdates = true
            updateChannelsIfNeeded()
        } else {
            channels = controller.channels
            preselectChannelIfNeeded()
        }
    }

    private var deeplinkCancellable: AnyCancellable?
    
    /// Checks for currently loaded channels for opening a channel with id.
    private func checkForDeeplinks() {
        guard let selectedChannelId else { return }
        do {
            let channelId = try ChannelId(cid: selectedChannelId)
            if let channel = channels.first(where: { $0.cid == channelId }) {
                selectedChannel = channel.channelSelectionInfo
            } else {
                // Start waiting for a channel list change because the channel is not part of the loaded list
                deeplinkCancellable = $channels
                    .map { Array($0) }
                    .compactMap { channels in
                        channels.first(where: { $0.cid == channelId })
                    }
                    .map(\.channelSelectionInfo)
                    .sink { [weak self] selection in
                        self?.deeplinkCancellable = nil
                        self?.selectedChannel = selection
                    }
            }
        } catch {
            log.error("Failed to select a channel with id \(selectedChannelId) (\(error))")
        }
    }

    private func makeDefaultChannelListController() {
        guard let currentUserId = chatClient.currentUserId else {
            observeClientIdChange()
            return
        }
        controller = chatClient.channelListController(
            query: .init(filter: .containMembers(userIds: [currentUserId]))
        )
    }

    private func setupChannelListController() {
        controller?.delegate = self

        updateChannels()

        loading = channels.isEmpty

        controller?.synchronize { [weak self] error in
            guard let self = self else { return }
            self.loading = false
            if error != nil {
                // handle error
                self.setChannelAlertType(.error)
            } else {
                // access channels
                self.updateChannels()
                self.checkForDeeplinks()
            }
        }
    }

    private func lastActiveMembers(for channel: ChatChannel) -> [ChatChannelMember] {
        channel.lastActiveMembers
            .sorted { $0.memberCreatedAt < $1.memberCreatedAt }
            .filter { $0.id != chatClient.currentUserId }
    }

    private func performSearch() {
        if searchText.isEmpty {
            clearSearchResults()
            return
        }

        switch searchType {
        case .messages:
            performMessageSearch()
        case .channels:
            performChannelSearch()
        default:
            break
        }
    }

    private func loadAdditionalMessageSearchResults(index: Int) {
        guard let messageSearchController = messageSearchController else {
            return
        }

        if index < messageSearchController.messages.count - 10 {
            return
        }

        if !loadingNextChannels {
            loadingNextChannels = true
            messageSearchController.loadNextMessages { [weak self] _ in
                guard let self = self else { return }
                self.loadingNextChannels = false
            }
        }
    }

    private func loadAdditionalChannelSearchResults(index: Int) {
        guard let channelSearchController else {
            return
        }

        if index < channelSearchController.channels.count - 10 {
            return
        }

        if !loadingNextChannels {
            loadingNextChannels = true
            channelSearchController.loadNextChannels { [weak self] _ in
                guard let self = self else { return }
                self.loadingNextChannels = false
            }
        }
    }

    /// Creates a new message search controller, sets its delegate, and triggers the search operation.
    open func performMessageSearch() {
        if messageSearchController == nil {
            messageSearchController = chatClient.messageSearchController()
        }
        loadingSearchResults = true
        messageSearchController?.search(text: searchText, sort: messageSearchSort) { [weak self] _ in
            self?.loadingSearchResults = false
            self?.messageSearchController?.delegate = self
            self?.updateMessageSearchResults()
        }
    }

    /// Creates a new channel search controller, sets its delegate, and triggers the search operation.
    open func performChannelSearch() {
        if channelSearchController == nil {
            channelSearchController = chatClient.channelSearchController()
        }
        loadingSearchResults = searchResults.isEmpty
        channelSearchController?.delegate = self
        channelSearchController?.search(text: searchText) { [weak self] _ in
            self?.loadingSearchResults = false
            self?.updateChannelSearchResults()
        }
    }

    private func updateMessageSearchResults() {
        guard let messageSearchController, searchType == .messages else {
            return
        }

        queue.async { [weak self, chatClient] in
            let results: [ChannelSelectionInfo] = messageSearchController.messages.compactMap { message in
                guard let channelId = message.cid else { return nil }
                guard let channel = chatClient.channelController(for: channelId).channel else {
                    return nil
                }
                return ChannelSelectionInfo(
                    channel: channel,
                    message: message,
                    searchType: .messages
                )
            }
            Task { @MainActor in
                self?.searchResults = results
            }
        }
    }

    private func updateChannelSearchResults() {
        guard let channelSearchController, searchType == .channels else {
            return
        }

        searchResults = channelSearchController.channels
            .compactMap { channel in
                ChannelSelectionInfo(
                    channel: channel,
                    message: channel.latestMessages.first,
                    searchType: .channels
                )
            }
    }

    private func clearSearchResults() {
        // Cancel the debounced searches before dropping the controllers, otherwise a search
        // that was already scheduled still reaches the backend after the field was cleared
        // and repopulates the results.
        messageSearchController?.clearResults()
        messageSearchController?.delegate = nil
        messageSearchController = nil
        channelSearchController?.clearResults()
        channelSearchController?.delegate = nil
        channelSearchController = nil
        searchResults = []
        loadingSearchResults = false
        updateChannels()
    }

    private func observeClientIdChange() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true, block: { [weak self] _ in
            guard let self else { return }
            StreamConcurrency.onMain {
                if self.chatClient.currentUserId != nil {
                    self.stopTimer()
                    self.makeDefaultChannelListController()
                    self.setupChannelListController()
                }
            }
        })
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func updateChannels() {
        channels = controller?.channels ?? [ChatChannel]()
        preselectChannelIfNeeded()
    }

    private func handleChannelAppearance() {
        if skippedChannelUpdates {
            skippedChannelUpdates = false
            updateChannels()
        }
    }

    private func updateChannelsIfNeeded() {
        if utils.messageListConfig.updateChannelsFromMessageList
            && ((selectedChannelIndex ?? 0) < 8)
            && !utils.messageCachingUtils.messageThreadShown {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.handleChannelAppearance()
            }
        }
    }
    
    private func scrollToAndOpen(channel: ChatChannel) {
        scrolledChannelId = channel.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.selectedChannel = .init(channel: channel, message: nil)
            self?.scrolledChannelId = nil
        }
    }

    private func observeChannelDismiss() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(dismissPresentedChannel),
            name: NSNotification.Name(dismissChannel),
            object: nil
        )
    }

    private func observeHideTabBar() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleHideTabBar),
            name: NSNotification.Name(hideTabBarNotification),
            object: nil
        )
    }

    @objc private func dismissPresentedChannel() {
        let dismissedChannelId = selectedChannel?.channel.cid
        selectedChannel = nil
        guard isSplitViewActive, utils.messageListConfig.iPadSplitViewEnabled else { return }
        // Keep the split view's detail showing a channel, e.g. after leaving the selected one.
        if let nextChannel = channels.first(where: { $0.cid != dismissedChannelId }) {
            selectedChannel = nextChannel.channelSelectionInfo
        } else {
            shouldPreselectChannel = true
        }
    }

    @objc private func handleHideTabBar() {
        hideTabBar = true
    }
}

internal let dismissChannel = "io.getstream.dismissChannel"

private let hideTabBarNotification = "io.getstream.hideTabBar"

func notifyChannelDismiss() {
    NotificationCenter.default.post(name: NSNotification.Name(dismissChannel), object: nil)
}

public func notifyHideTabBar() {
    NotificationCenter.default.post(name: NSNotification.Name(hideTabBarNotification), object: nil)
}

/// Enum for the type of alert presented in the channel list view.
public enum ChannelAlertType: Equatable {
    case muteChannel(ChatChannel)
    case deleteChannel(ChatChannel)
    case error
}

/// Enum describing the type of the custom popup for channel actions.
public enum ChannelPopupType: Equatable {
    /// Shows the 'more actions' popup.
    case moreActions(ChatChannel)
}

/// The type of data the channel list should perform a search.
public final class ChannelListSearchType: Equatable, Sendable {
    let type: String

    private init(type: String) {
        self.type = type
    }

    public static let channels = ChannelListSearchType(type: "channels")
    public static let messages = ChannelListSearchType(type: "messages")
    /// Searches the sections of `UnifiedSearchConfig.sections` at once: channels and messages by default, and people
    /// when `.users` is included.
    ///
    /// The results are shown grouped in sections, like in `UnifiedSearchView`.
    public static let unified = ChannelListSearchType(type: "unified")
    
    public static func == (lhs: ChannelListSearchType, rhs: ChannelListSearchType) -> Bool {
        lhs.type == rhs.type
    }
}
