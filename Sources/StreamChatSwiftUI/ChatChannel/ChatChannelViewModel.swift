//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import StreamChat
import SwiftUI

/// View model for the `ChatChannelView`.
@MainActor open class ChatChannelViewModel: ObservableObject, MessagesDataSource, EventsControllerDelegate {
    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils
    @Injected(\.images) private var images
    
    private var channelDataSource: ChannelDataSource
    private var eventsController: EventsController?
    private var cancellables = Set<AnyCancellable>()
    private var lastRefreshThreshold = 200
    private let refreshThreshold = 200
    private static let newerMessagesLimit: Int = {
        if #available(iOS 17, *) {
            // On iOS 17 we can maintain the scroll position.
            return 25
        } else {
            return 5
        }
    }()
    
    private var timer: Timer?
    private var currentDate: Date? {
        didSet {
            handleDateChange()
        }
    }

    private var isActive = true
    private var readsString = ""
    /// Whether the channel can currently be marked as read (user has seen first unread / is caught up).
    @Published public private(set) var canMarkRead = false
    private var hasSetInitialCanMarkRead = false
    private var pendingMarkReadMessageId: MessageId?
    private var currentUserSentNewMessage = false
    
    private lazy var messagesDateFormatter = utils.dateFormatter
    private lazy var messageCachingUtils = utils.messageCachingUtils
    
    private var loadingPreviousMessages: Bool = false
    private var loadingMessagesAround: Bool = false
    private var scrollsToUnreadAfterJumpToMessage = false
    private var scrollsToLatestAfterLoadingFirstPage = false
    private var disableDateIndicator = false
    private var channelName = ""
    private var onlineIndicatorShown = false
    private var lastReadMessageId: String?
    var throttler = Throttler(interval: 3, broadcastLatestEvent: true, queue: .main)
    
    public var channelController: ChatChannelController
    public var messageController: ChatMessageController?
    
    @Published public var scrolledId: String?
    @Published public var highlightedMessageId: String?
    @Published public var listId = UUID().uuidString
    // A boolean to skip highlighting of a message when scrolling to it.
    // This is used for scenarios when scrolling to message Id should not highlight it.
    var skipHighlightMessageId: String?

    @Published public var showScrollToLatestButton = false {
        didSet {
            checkTypingIndicator()
            checkHeaderType()
        }
    }

    @Published var showAlertBanner = false

    @Published public var currentDateString: String?
    @Published public var messages = [ChatMessage]() {
        didSet {
            if utils.messageListConfig.groupMessages {
                groupMessages()
            }
        }
    }

    @Published public var messagesGroupingInfo = [String: [String]]()
    @Published public var currentSnapshot: UIImage? {
        didSet {
            withAnimation {
                reactionsShown = currentSnapshot != nil
                    && utils.messageListConfig.messagePopoverEnabled
                    && channel?.isFrozen != true
            }
        }
    }

    @Published public var reactionsShown = false {
        didSet {
            // When reactions are shown, the navigation bar is hidden.
            // Check the header type and trigger an update.
            checkHeaderType()
        }
    }

    @Published public var bouncedMessage: ChatMessage?
    @Published public var bouncedActionsViewShown = false {
        didSet {
            if bouncedActionsViewShown == false {
                bouncedMessage = nil
            }
        }
    }

    @Published public var quotedMessage: ChatMessage? {
        didSet {
            if oldValue != nil && quotedMessage == nil {
                disableDateIndicator = true
            }
        }
    }

    @Published public var editedMessage: ChatMessage?
    @Published public var channelHeaderType: ChannelHeaderType = .regular
    @Published public var threadMessage: ChatMessage?
    @Published public var threadMessageShown = false {
        didSet {
            if threadMessageShown == false {
                threadMessage = nil
            }
            utils.messageCachingUtils.messageThreadShown = threadMessageShown
        }
    }

    @Published public var shouldShowInlineTypingIndicator = false
    @Published public var shouldShowNavigationBarTypingIndicator = false
    @Published public var scrollPosition: String?
    @Published public private(set) var loadingNextMessages: Bool = false
    @Published public var firstUnreadMessageId: String? {
        didSet {
            if oldValue != nil && firstUnreadMessageId == nil && (channel?.unreadCount.messages ?? 0) > 0 {
                channelController.markRead()
            }
        }
    }

    @Published public var reactionsDetailMessage: ChatMessage?

    // A boolean value indicating if the user marked a message as unread
    // in the current session of the channel. If it is true,
    // it should not call markRead() in any scenario.
    public var currentUserMarkedMessageUnread: Bool = false

    // A message the user marked as unread keeps the jump-to-unread button available,
    // so the message list must not treat the channel as readable.
    var canMarkReadInMessageList: Bool {
        canMarkRead && !currentUserMarkedMessageUnread
    }

    @Published public private(set) var channel: ChatChannel? {
        didSet {
            if channel != nil { channelLoadingState = .loaded }
        }
    }

    /// The state of loading the channel, which is shown until the channel is loaded.
    @Published public private(set) var channelLoadingState: ChatChannelLoadingState

    /// When the channel is created, if it is not created yet.
    public let channelCreation: ChatChannelCreation

    @Published private(set) var uncreatedChannelMembers: [ChatUser] = []
    private(set) var uncreatedChannelMemberIds: [UserId] = []

    private var loadChannelToken = UUID()
    private var needsSyncOnReconnect = false

    public var isMessageThread: Bool {
        messageController != nil
    }

    /// Creates the view model of a channel.
    ///
    /// - Parameters:
    ///   - channelController: The controller of the channel.
    ///   - messageController: The controller of the parent message, when the view model is for a thread.
    ///   - scrollToMessage: The message to scroll to once the channel is shown.
    public init(
        channelController: ChatChannelController,
        messageController: ChatMessageController? = nil,
        scrollToMessage: ChatMessage? = nil
    ) {
        self.channelController = channelController
        channelCreation = .onOpen
        channelLoadingState = channelController.channel == nil ? .loading : .loaded
        if let messageController {
            self.messageController = messageController
            channelDataSource = MessageThreadDataSource(
                channelController: channelController,
                messageController: messageController
            )
        } else {
            channelDataSource = ChatChannelDataSource(controller: channelController)
        }
        setUp(messageController: messageController, scrollToMessage: scrollToMessage)
    }

    /// Creates the view model of a channel.
    ///
    /// - Parameters:
    ///   - channelController: The controller of the channel.
    ///   - messageController: The controller of the parent message, when the view model is for a thread.
    ///   - scrollToMessage: The message to scroll to once the channel is shown.
    ///   - channelCreation: When the channel is created, if it is not created yet. With
    ///   ``ChatChannelCreation/onFirstMessage``, a channel is created only when the first
    ///   message is sent.
    ///   - initialChannel: A channel to show right away when the controller has not loaded it from local
    ///   storage yet, while synchronization loads its messages in the background.
    public init(
        channelController: ChatChannelController,
        messageController: ChatMessageController? = nil,
        scrollToMessage: ChatMessage? = nil,
        channelCreation: ChatChannelCreation,
        initialChannel: ChatChannel? = nil
    ) {
        self.channelController = channelController
        self.channelCreation = channelCreation
        let resolvedChannel = channelController.channel ?? initialChannel
        if resolvedChannel != nil {
            channelLoadingState = .loaded
        } else if channelCreation.createsOnFirstMessage {
            channelLoadingState = .uncreated
        } else {
            channelLoadingState = .loading
        }
        if let messageController {
            self.messageController = messageController
            channelDataSource = MessageThreadDataSource(
                channelController: channelController,
                messageController: messageController
            )
        } else {
            channelDataSource = ChatChannelDataSource(controller: channelController)
        }
        setUp(
            messageController: messageController,
            scrollToMessage: scrollToMessage,
            initialChannel: initialChannel
        )
    }

    private func setUp(
        messageController: ChatMessageController?,
        scrollToMessage: ChatMessage?,
        initialChannel: ChatChannel? = nil
    ) {
        messageController?.synchronize()
        channelDataSource.delegate = self
        messages = channelDataSource.messages
        channel = channelController.channel ?? initialChannel
        if channelCreation.createsOnFirstMessage && channel == nil {
            channelController.createsChannelOnFirstMessage = true
            updateUncreatedChannelMembers()
        }
        let shouldLoadChannel = messageController == nil
            && (InjectedValues[\.utils].shouldSyncChannelControllerOnAppear(channelController)
                || (channelCreation.createsOnFirstMessage && channel == nil))
        if shouldLoadChannel {
            loadChannel()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            if let scrollToMessage, let parentMessageId = scrollToMessage.parentMessageId, messageController == nil {
                let message = self?.channelController.dataStore.message(id: parentMessageId)
                self?.threadMessage = message
                self?.threadMessageShown = true
                self?.messageCachingUtils.jumpToReplyId = scrollToMessage.messageId
            } else if messageController != nil, let jumpToReplyId = self?.messageCachingUtils.jumpToReplyId {
                self?.scrolledId = jumpToReplyId
                // Clear scroll ID after 2 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    self?.scrolledId = nil
                }
                self?.highlightMessage(withId: jumpToReplyId)
                self?.messageCachingUtils.jumpToReplyId = nil
            } else if messageController == nil {
                self?.scrolledId = scrollToMessage?.messageId
            }
        }
              
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(didReceiveMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onViewAppear),
            name: .messageSheetHiddenNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onViewDissappear),
            name: .messageSheetShownNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onShowChannelAlertBanner),
            name: .showChannelAlertBannerNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onJumpToMessage(_:)),
            name: .jumpToMessageNotification,
            object: nil
        )

        if messageController == nil {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(selectedMessageThread(notification:)),
                name: MessageRepliesConstants.threadMessageNavigationNotification,
                object: nil
            )
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(selectedMessageInChannel(notification:)),
                name: MessageRepliesConstants.channelMessageNavigationNotification,
                object: nil
            )
        }
                
        channelName = channel?.name ?? ""
        checkHeaderType()
        checkUnreadCount()

        eventsController = channelController.client.eventsController()
        eventsController?.delegate = self
    }

    @objc
    private func selectedMessageThread(notification: Notification) {
        resignFirstResponder()
        guard let parentId = notification.userInfo?[MessageRepliesConstants.threadMessageParentId] as? String else { return }
        let message = messages.first(where: { $0.messageId == parentId }) ?? channelController.dataStore.message(id: parentId)
        threadMessage = message
        threadMessageShown = true
        if let replyId = notification.userInfo?[MessageRepliesConstants.threadMessageReplyId] as? String {
            messageCachingUtils.jumpToReplyId = replyId
        }
    }

    @objc
    private func onJumpToMessage(_ notification: Notification) {
        guard let request = notification.object as? JumpToMessageRequest else { return }
        guard request.cid == channelController.cid else { return }
        guard request.parentMessageId == messageController?.messageId else { return }
        if request.messageId == messages.first?.messageId {
            scrollToLastMessage()
            highlightMessage(withId: request.messageId)
        } else {
            _ = jumpToMessage(messageId: request.messageId, skipThreadNavigation: true)
        }
    }

    @objc
    private func selectedMessageInChannel(notification: Notification) {
        resignFirstResponder()
        guard let messageId = notification.userInfo?[MessageRepliesConstants.channelMessageMessageId] as? String else { return }
        threadMessageShown = false
        _ = jumpToMessage(messageId: messageId, skipThreadNavigation: true)
    }
    
    @objc
    private func onShowChannelAlertBanner() {
        showAlertBanner = true
    }
    
    @objc
    private func didReceiveMemoryWarning() {
        messageCachingUtils.clearCache()
    }
    
    @objc
    private func applicationWillEnterForeground() {
        guard let first = messages.first else { return }
        if canMarkRead {
            sendReadEventIfNeeded(for: first)
        }
        if shouldMarkThreadRead {
            sendThreadReadEvent()
        }
    }
    
    public func scrollToLastMessage() {
        if channelDataSource.hasLoadedAllNextMessages {
            updateScrolledIdToNewestMessage()
            showScrollToLatestButton = false
            return
        }

        scrollsToLatestAfterLoadingFirstPage = true
        channelDataSource.loadFirstPage { [weak self] _ in
            guard let self, self.channelDataSource.hasLoadedAllNextMessages else { return }
            self.finishScrollingToLatestAfterLoadingFirstPage()
        }
    }

    /// The user tapped on the message sent button.
    public func messageSentTapped() {
        currentUserSentNewMessage = true
    }

    public func jumpToMessage(messageId: String) -> Bool {
        jumpToMessage(messageId: messageId, skipThreadNavigation: false)
    }

    private func jumpToMessage(messageId: String, skipThreadNavigation: Bool) -> Bool {
        if messageId == .unknownMessageId {
            if firstUnreadMessageId == nil, let lastReadMessageId {
                scrollsToUnreadAfterJumpToMessage = true
                channelDataSource.loadPageAroundMessageId(lastReadMessageId) { error in
                    if error != nil {
                        log.error("Error loading messages around message \(messageId)")
                    }
                }
            }
            return false
        }
        if messageId == messages.first?.messageId {
            scrolledId = nil
            return true
        } else {
            let baseId = messageId
            let alreadyLoaded = messages.map(\.id).contains(baseId)
            if alreadyLoaded {
                if scrolledId == nil {
                    scrolledId = messageId
                }
                // Clear scroll ID after 2 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    self?.scrolledId = nil
                }
                highlightMessage(withId: messageId)
                return true
            } else {
                let message = channelController.dataStore.message(id: baseId)
                if let parentMessageId = message?.parentMessageId, !isMessageThread, !skipThreadNavigation {
                    let parentMessage = channelController.dataStore.message(id: parentMessageId)
                    threadMessage = parentMessage
                    threadMessageShown = true
                    messageCachingUtils.jumpToReplyId = message?.messageId
                    return false
                }
                
                scrolledId = nil
                if loadingMessagesAround {
                    return false
                }
                loadingMessagesAround = true
                channelDataSource.loadPageAroundMessageId(baseId) { [weak self, channelController] error in
                    if error != nil {
                        log.error("Error loading messages around message \(messageId)")
                        return
                    }
                    var toJumpId = messageId
                    if toJumpId == baseId, let message = channelController.dataStore.message(id: toJumpId) {
                        toJumpId = message.messageId
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                        self?.scrolledId = toJumpId
                        self?.loadingMessagesAround = false
                        self?.highlightMessage(withId: toJumpId)
                    }
                }
                return false
            }
        }
    }

    /// Highlights the message background.
    ///
    /// - Parameter messageId: The ID of the message to highlight.
    public func highlightMessage(withId messageId: MessageId) {
        if skipHighlightMessageId == messageId {
            skipHighlightMessageId = nil
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.highlightedMessageId = messageId
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
            withAnimation {
                self?.highlightedMessageId = nil
            }
        }
    }

    open func handleMessageAppear(index: Int, scrollDirection: ScrollDirection) {
        if !messages.indices.contains(index) || loadingMessagesAround {
            return
        }
        
        let message = messages[index]
        if scrollDirection == .up {
            checkForOlderMessages(index: index)
        } else {
            checkForNewerMessages(index: index)
        }
        if let firstUnreadMessageId, firstUnreadMessageId.contains(message.id), hasSetInitialCanMarkRead {
            canMarkRead = true
        }
        if utils.messageListConfig.dateIndicatorPlacement == .overlay {
            save(lastDate: message.createdAt)
        }
        if channelDataSource.hasLoadedAllNextMessages {
            let isActive = UIApplication.shared.applicationState == .active
            if isActive && canMarkRead {
                sendReadEventIfNeeded(for: message)
            }
        }
        if index == 0 && shouldMarkThreadRead {
            sendThreadReadEvent()
        }
    }
    
    open func groupMessages() {
        var temp = [String: [String]]()
        for (index, message) in messages.enumerated() {
            let date = message.createdAt
            temp[message.id] = []
            if index == 0 {
                temp[message.id] = [firstMessageKey]
                continue
            } else if index == messages.count - 1 {
                temp[message.id] = [lastMessageKey]
            }
            
            let previous = index - 1
            let previousMessage = messages[previous]
            let currentAuthorId = message.author.id
            let previousAuthorId = previousMessage.author.id

            if currentAuthorId != previousAuthorId {
                temp[message.id]?.append(firstMessageKey)
                var prevInfo = temp[previousMessage.id] ?? []
                prevInfo.append(lastMessageKey)
                temp[previousMessage.id] = prevInfo
            }

            if previousMessage.type == .error
                || previousMessage.type == .ephemeral
                || previousMessage.type == .system {
                temp[message.id] = [firstMessageKey]
                continue
            }

            let delay = previousMessage.createdAt.timeIntervalSince(date)
            let showMessageEditedLabel = utils.messageListConfig.isMessageEditedLabelEnabled
                && message.textUpdatedAt != nil

            if delay > utils.messageListConfig.maxTimeIntervalBetweenMessagesInGroup
                || showMessageEditedLabel {
                temp[message.id]?.append(firstMessageKey)
                var prevInfo = temp[previousMessage.id] ?? []
                prevInfo.append(lastMessageKey)
                temp[previousMessage.id] = prevInfo
            }
            
            if temp[message.id]?.isEmpty == true {
                temp[message.id] = nil
            }
        }
        
        messagesGroupingInfo = temp
    }
    
    func dataSource(
        channelDataSource: ChannelDataSource,
        didUpdateMessages messages: [ChatMessage],
        changes: [ListChange<ChatMessage>]
    ) {
        if !isActive {
            return
        }
        
        // Set unread state before updating messages for ensuring the state is up to date before `handleMessageAppear` is called
        if lastReadMessageId != nil && firstUnreadMessageId == nil {
            firstUnreadMessageId = channelDataSource.firstUnreadMessageId
        }
        
        if shouldAnimate(changes: changes) {
            withAnimation {
                self.messages = messages
            }
        } else {
            self.messages = messages
        }
        
        refreshMessageListIfNeeded()
        
        // Jump to a message but we were already scrolled to the bottom
        if !channelDataSource.hasLoadedAllNextMessages {
            showScrollToLatestButton = true
        }
        
        // Set scroll id after the message id has changed
        if scrollsToUnreadAfterJumpToMessage, let firstUnreadMessageId {
            scrollsToUnreadAfterJumpToMessage = false
            scrolledId = firstUnreadMessageId
        }
        
        if scrollsToLatestAfterLoadingFirstPage {
            if channelDataSource.hasLoadedAllNextMessages {
                finishScrollingToLatestAfterLoadingFirstPage()
            }
        } else if !showScrollToLatestButton && scrolledId == nil && !loadingNextMessages {
            updateScrolledIdToNewestMessage()
        } else if currentUserSentNewMessage && changes.contains(where: \.isInsertion) {
            if channelDataSource.hasLoadedAllNextMessages {
                updateScrolledIdToNewestMessage()
            }
            currentUserSentNewMessage = false
        }
        
        if let pendingMarkReadMessageId,
           let pendingMarkReadMessage = messages.first(where: { $0.id == pendingMarkReadMessageId }),
           !pendingMarkReadMessage.isLocalOnly {
            self.pendingMarkReadMessageId = nil
            sendReadEventIfNeeded(for: pendingMarkReadMessage)
        }
    }
    
    func dataSource(
        channelDataSource: ChannelDataSource,
        didUpdateChannel channel: EntityChange<ChatChannel>,
        channelController: ChatChannelController
    ) {
        self.channel = channel.item
        checkReadIndicators(for: channel)
        checkTypingIndicator()
        checkHeaderType()
        checkOnlineIndicator()
        checkUnreadCount()
    }

    /// Loads the channel, which is created when it does not exist yet, unless it is created on the first message.
    ///
    /// The view calls it when it opens, and again from the retry button when the channel failed to load.
    public func loadChannel() {
        if channelCreation.createsOnFirstMessage && channel == nil {
            channelController.createsChannelOnFirstMessage = true
            updateUncreatedChannelMembers()
            channelLoadingState = .uncreated
        }

        if channelController.channel == nil {
            if channel != nil || channelCreation.createsOnFirstMessage {
                if !hasStoredDirectMessageChannel && !canQueryServerNow {
                    needsSyncOnReconnect = true
                    return
                }
            } else if case .disconnected = channelController.client.connectionStatus {
                // A channel that is not stored can't load while offline, and its request would only time out later.
                channelLoadingState = .failed
                return
            }
        }

        needsSyncOnReconnect = false
        let token = UUID()
        loadChannelToken = token
        if channel == nil && !channelCreation.createsOnFirstMessage {
            channelLoadingState = .loading
        }
        channelController.synchronize { [weak self] error in
            guard let self, token == loadChannelToken else { return }
            if error != nil, channelController.channel == nil, channel != nil || channelCreation.createsOnFirstMessage {
                needsSyncOnReconnect = true
            }
            guard channel == nil else { return }
            if channelCreation.createsOnFirstMessage {
                channelLoadingState = .uncreated
            } else {
                channelLoadingState = .failed
            }
        }
        if channel == nil, let loadedChannel = channelController.channel {
            channel = loadedChannel
        }
    }

    private var canQueryServerNow: Bool {
        switch channelController.client.connectionStatus {
        case .connected, .initialized:
            return true
        case .connecting, .disconnecting, .disconnected:
            return false
        @unknown default:
            return true
        }
    }

    private var hasStoredDirectMessageChannel: Bool {
        guard channelCreation.createsOnFirstMessage, channelController.cid == nil else { return false }
        let otherIds = otherMemberIds
        guard otherIds.count == 1, let otherUserId = otherIds.first else { return false }
        return channelController.dataStore.directMessageChannel(
            with: otherUserId,
            type: channelController.channelQuery.type,
            team: channelController.channelQuery.team
        ) != nil
    }

    private var otherMemberIds: [UserId] {
        let currentUserId = channelController.client.currentUserId
        return channelController.channelQuery.memberIds
            .subtracting([currentUserId].compactMap { $0 })
            .sorted()
    }

    private func updateUncreatedChannelMembers() {
        let currentUserId = channelController.client.currentUserId
        let preloadedById = Dictionary(
            channelCreation.members
                .filter { $0.id != currentUserId }
                .map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let ids = otherMemberIds
        uncreatedChannelMemberIds = ids
        if ids.isEmpty {
            uncreatedChannelMembers = channelCreation.members.filter { $0.id != currentUserId }
        } else {
            uncreatedChannelMembers = ids.compactMap { id in
                preloadedById[id] ?? channelController.dataStore.user(id: id)
            }
        }
    }

    public func showReactionOverlay(for view: AnyView) {
        currentSnapshot = utils.snapshotCreator.makeSnapshot(for: view)
    }

    public func showBouncedActionsView(for message: ChatMessage) {
        bouncedActionsViewShown = true
        bouncedMessage = message
    }

    public func deleteMessage(_ message: ChatMessage) {
        if channelController.hasPendingMessage(id: message.id) {
            channelController.deletePendingMessage(id: message.id)
            return
        }
        guard let cid = message.cid else { return }
        let messageController = chatClient.messageController(cid: cid, messageId: message.id)
        messageController.deleteMessage()
    }

    public func resendMessage(_ message: ChatMessage) {
        if channelController.hasPendingMessage(id: message.id) {
            channelController.resendPendingMessage(id: message.id)
            return
        }
        guard let cid = message.cid else { return }
        let messageController = chatClient.messageController(cid: cid, messageId: message.id)
        messageController.resendMessage()
    }

    public func editMessage(_ message: ChatMessage) {
        messageActionExecuted(.init(message: message, identifier: "edit"))
    }

    open func messageActionExecuted(_ messageActionInfo: MessageActionInfo) {
        utils.messageActionsResolver.resolveMessageAction(
            info: messageActionInfo,
            viewModel: self
        )
    }
    
    @objc public func onViewAppear() {
        utils.originalTranslationsStore.clear()
        setActive()
        messages = channelDataSource.messages
        firstUnreadMessageId = channelDataSource.firstUnreadMessageId
        checkNameChange()
    }
    
    @objc public func onViewDissappear() {
        guard isActive else { return }
        isActive = false
        throttler.cancel()
        if shouldMarkChannelRead {
            channelController.markRead()
        }
    }
    
    public func setActive() {
        isActive = true
    }

    open func eventsController(_ controller: EventsController, didReceiveEvent event: Event) {
        if let connectionEvent = event as? ConnectionStatusUpdated {
            if connectionEvent.connectionStatus == .connected {
                if channelController.hasFailedPendingMessages {
                    needsSyncOnReconnect = false
                    channelController.retryFailedPendingMessages()
                } else if needsSyncOnReconnect, channelController.channel == nil {
                    loadChannel()
                }
            }
            return
        }

        guard let pendingEvent = event as? NewMessagePendingEvent else { return }
        guard pendingEvent.cid == channelController.cid else { return }

        let newMessage = pendingEvent.message
        let isRelevantMessage = isMessageThread
            ? newMessage.parentMessageId == messageController?.messageId
            : !newMessage.isPartOfThread
        guard newMessage.isSentByCurrentUser, isRelevantMessage else { return }
        guard !channelDataSource.hasLoadedAllNextMessages else { return }

        scrollToLastMessage()
    }
    
    // MARK: - private

    private func checkForOlderMessages(index: Int) {
        guard index >= messages.count - 25 else { return }
        guard !loadingPreviousMessages else { return }
        guard !channelController.hasLoadedAllPreviousMessages else { return }
        
        log.debug("Loading previous messages")
        loadingPreviousMessages = true
        channelDataSource.loadPreviousMessages(
            before: nil,
            limit: utils.messageListConfig.pageSize,
            completion: { [weak self] _ in
                guard let self else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.loadingPreviousMessages = false
                }
            }
        )
    }
        
    private func checkForNewerMessages(index: Int) {
        guard messages.indices.contains(index) else { return }
        guard index <= 5 else { return }
        guard !loadingNextMessages else { return }
        guard !channelController.hasLoadedAllNextMessages else { return }
        
        loadingNextMessages = true
        
        if scrollPosition != messages.first?.messageId {
            scrollPosition = messages[index].messageId
        }

        channelDataSource.loadNextMessages(limit: Self.newerMessagesLimit) { [weak self] _ in
            guard let self else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.loadingNextMessages = false
            }
        }
    }
    
    private func save(lastDate: Date) {
        if disableDateIndicator {
            enableDateIndicator()
            return
        }
        
        currentDate = lastDate
        timer?.invalidate()
        timer = Timer.scheduledTimer(
            withTimeInterval: 0.5,
            repeats: false,
            block: { [weak self] _ in
                StreamConcurrency.onMain {
                    self?.currentDate = nil
                }
            }
        )
    }
    
    private func sendReadEventIfNeeded(for message: ChatMessage) {
        guard let channel, let currentUserId = chatClient.currentUserId else { return }
        if currentUserMarkedMessageUnread {
            return
        }
        if let read = channel.read(for: currentUserId), read.lastReadAt > message.createdAt {
            return
        }
        if message.isLocalOnly {
            pendingMarkReadMessageId = message.id
            return
        }
        // First request runs immediately via Throttler; later calls within the
        // interval are coalesced. We keep `firstUnreadMessageId` set which keeps
        // showing the new messages header in the channel view.
        throttler.execute { [weak self] in
            self?.channelController.markRead()
        }
    }
    
    private func refreshMessageListIfNeeded() {
        let count = messages.count
        if count > lastRefreshThreshold {
            lastRefreshThreshold = lastRefreshThreshold + refreshThreshold
            listId = UUID().uuidString
        }
    }
    
    private func checkReadIndicators(for channel: EntityChange<ChatChannel>) {
        switch channel {
        case let .update(chatChannel):
            let newReadsString = chatChannel.readsString
            if readsString == "" {
                readsString = newReadsString
                return
            }
            if readsString != newReadsString && isActive {
                messages = channelDataSource.messages
                readsString = newReadsString
            }
        default:
            log.debug("skip updating of messages in channel update")
        }
    }
    
    private func checkNameChange() {
        let currentChannelName = channel?.name ?? ""
        var nameChanged = false
        
        if currentChannelName != channelName {
            channelName = currentChannelName
            nameChanged = true
        }
        
        if nameChanged {
            triggerHeaderChange()
        }
    }
    
    private func checkOnlineIndicator() {
        guard let channel else { return }
        let updated = !channel.lastActiveMembers.filter { member in
            member.id != chatClient.currentUserId && member.isOnline
        }.isEmpty
        
        if updated != onlineIndicatorShown {
            onlineIndicatorShown = updated
            triggerHeaderChange()
        }
    }
    
    private func triggerHeaderChange() {
        // Toolbar is not updated unless there's a state change.
        // Therefore, we manually need to update the state for a short period of time.
        let headerType = channelHeaderType
        channelHeaderType = .typingIndicator
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.channelHeaderType = headerType
        }
    }
    
    private func checkHeaderType() {
        let type: ChannelHeaderType
        if !reactionsShown && isMessageThread {
            type = .messageThread
        } else if shouldShowNavigationBarTypingIndicator {
            type = .typingIndicator
        } else {
            type = .regular
        }
        
        if type != channelHeaderType {
            channelHeaderType = type
        } else if type == .typingIndicator {
            // Toolbar is not updated when new user starts typing.
            // Therefore, we shortly update the state to regular to trigger an update.
            channelHeaderType = .regular
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.channelHeaderType = .typingIndicator
            }
        }
    }
    
    private func checkUnreadCount() {
        guard !isMessageThread else { return }
        
        guard let channel = channelController.channel else { return }
        // Delay marking any messages as read until channel has loaded for the first time (slow internet + observer delay)
        guard !hasSetInitialCanMarkRead else { return }
        hasSetInitialCanMarkRead = true
        canMarkRead = true
        
        if channel.unreadCount.messages > 0 {
            if channelDataSource.firstUnreadMessageId != nil {
                firstUnreadMessageId = channelController.firstUnreadMessageId
                canMarkRead = false
            } else if channelController.lastReadMessageId != nil {
                lastReadMessageId = channelController.lastReadMessageId
                canMarkRead = false
            }
        }
    }

    private var shouldMarkChannelRead: Bool {
        guard !isMessageThread else { return false }
        guard hasSetInitialCanMarkRead, canMarkRead else { return false }
        guard !currentUserMarkedMessageUnread else { return false }
        guard !showScrollToLatestButton else { return false }
        guard pendingMarkReadMessageId == nil else { return false }
        guard messages.first?.isLocalOnly != true else { return false }
        return channelDataSource.hasLoadedAllNextMessages
    }

    private var shouldMarkThreadRead: Bool {
        guard UIApplication.shared.applicationState == .active else {
            return false
        }
        guard messageController?.replies.isEmpty == false else {
            return false
        }
        
        return channelDataSource.hasLoadedAllNextMessages
    }

    private func sendThreadReadEvent() {
        throttler.execute { [weak self] in
            self?.messageController?.markThreadRead()
        }
    }

    private func handleDateChange() {
        guard showScrollToLatestButton == true, let currentDate else {
            currentDateString = nil
            return
        }
        
        let dateString = utils.messageDateSeparatorFormatter.format(currentDate)
        if currentDateString != dateString {
            currentDateString = dateString
        }
    }
    
    private func shouldAnimate(changes: [ListChange<ChatMessage>]) -> Bool {
        if !utils.messageListConfig.messageDisplayOptions.animateChanges {
            return false
        }
        if loadingMessagesAround || loadingPreviousMessages || loadingNextMessages {
            return false
        }
        if channelController.channel == nil {
            return false
        }
        
        var animateChanges = false
        for change in changes {
            switch change {
            case .insert,
                 .remove:
                // When messages render from the top, insertions/removals must not
                // animate: the implicit bottom spacer would resize and the whole
                // stack would appear to shift instead of the row simply appearing.
                if utils.messageListConfig.shouldMessagesStartAtTheTop {
                    continue
                }
                return true
            case let .update(message, index: index):
                guard index.row >= messages.startIndex, index.row < messages.endIndex else { continue }
                let existingDisplayedMessage = messages[index.row]
                let animateReactions = message.reactionScoresId != existingDisplayedMessage.reactionScoresId
                    && utils.messageListConfig.messageDisplayOptions.shouldAnimateReactions
                if animateReactions,
                   message.messageId != existingDisplayedMessage.messageId
                   || message.type == .ephemeral
                   || !message.linkAttachments.isEmpty {
                    animateChanges = message.linkAttachments.isEmpty
                }
            case .move:
                continue
            @unknown default:
                continue
            }
        }
        
        return animateChanges
    }
    
    private func enableDateIndicator() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.disableDateIndicator = false
        }
    }
    
    private func checkTypingIndicator() {
        guard let channel, channel.config.typingEventsEnabled else {
            shouldShowInlineTypingIndicator = false
            shouldShowNavigationBarTypingIndicator = false
            return
        }
        
        let isTyping = !channel.currentlyTypingUsersFiltered(currentUserId: chatClient.currentUserId).isEmpty
        let placement = utils.messageListConfig.typingIndicatorPlacement
        
        shouldShowInlineTypingIndicator = isTyping && placement != .navigationBar
        shouldShowNavigationBarTypingIndicator = switch placement {
        case .navigationBar: isTyping
        case .inline: false
        case .automatic: isTyping && showScrollToLatestButton
        }
    }
    
    private func updateScrolledIdToNewestMessage() {
        if scrolledId != nil {
            scrolledId = nil
        }
        scrolledId = messages.first?.messageId
    }

    private func finishScrollingToLatestAfterLoadingFirstPage() {
        guard scrollsToLatestAfterLoadingFirstPage else { return }
        scrollsToLatestAfterLoadingFirstPage = false
        updateScrolledIdToNewestMessage()
        showScrollToLatestButton = false
    }
    
    private func cleanupAudioPlayer() {
        guard let audioPlayer = utils._audioPlayer else { return }
        audioPlayer.seek(to: 0)
        audioPlayer.updateRate(.normal)
        audioPlayer.stop()
        utils._audioPlayer = nil
        utils._audioSessionHandler?.resetPlaybackState()
    }
    
    deinit {
        // Actor isolated deinit is in 6.2
        StreamConcurrency.onMain {
            messageCachingUtils.clearCache()
            if messageController == nil {
                utils.channelControllerFactory.clearCurrentController()
                cleanupAudioPlayer()
                utils.mediaLoader.trimImageMemoryCache(toCost: utils.messageListConfig.cacheSizeOnChatDismiss)
            }
        }
    }
}

extension ChatMessage {
    @MainActor public var scrollMessageId: String {
        messageId
    }
    
    @MainActor var messageId: String {
        InjectedValues[\.utils].messageIdBuilder.makeMessageId(for: self)
    }
    
    var baseId: String {
        isDeleted ? "\(id)$deleted" : "\(id)$"
    }
    
    var pinStateId: String {
        pinDetails != nil ? "pinned" : "notPinned"
    }
    
    var repliesCountId: String {
        var repliesCountId = ""
        if replyCount > 0 {
            repliesCountId = "\(replyCount)"
        }

        return repliesCountId
    }
    
    var reactionScoresId: String {
        var output = ""
        if reactionScores.isEmpty {
            return output
        }
        let sorted = reactionScores.keys.sorted { type1, type2 in
            type1.id > type2.id
        }
        for key in sorted {
            let score = reactionScores[key] ?? 0
            output += "\(key.rawValue)\(score)"
        }
        return output
    }
}

extension ChatChannel {
    var readsString: String {
        reads.map { read in
            "\(read.user.id)-\(read.lastReadAt)"
        }
        .sorted()
        .joined(separator: "-")
    }
}

/// The type of header shown in the chat channel screen.
public enum ChannelHeaderType {
    /// The regular header showing the channel name and members.
    case regular
    /// The header shown in message threads.
    case messageThread
    /// The header shown when someone is typing.
    case typingIndicator
}

let firstMessageKey = "firstMessage"
let lastMessageKey = "lastMessage"

struct JumpToMessageRequest {
    let cid: ChannelId?
    // `nil` for the message list of the channel.
    let parentMessageId: MessageId?
    let messageId: MessageId
}

extension Notification.Name {
    /// A notification for notifying when an error occured and an alert banner should be shown at the top of the message list.
    static let showChannelAlertBannerNotification = Notification.Name("showChannelAlertBannerNotification")
    
    /// A notification for showing a snack bar at the bottom of the channel. The `object` should be a `String` with the text.
    static let showChannelSnackBarNotification = Notification.Name("showChannelSnackBarNotification")

    /// A notification for scrolling a message list to a message and highlighting it. The `object` should be a `JumpToMessageRequest`.
    static let jumpToMessageNotification = Notification.Name("jumpToMessageNotification")
    
    /// A notification for notifying when message dismissed a sheet.
    static let messageSheetHiddenNotification = Notification.Name("messageSheetHiddenNotification")
    
    /// A notification for notifying when message view displays a sheet.
    ///
    /// When a sheet is presented, the message cell is not reloaded.
    static let messageSheetShownNotification = Notification.Name("messageSheetShownNotification")
}

/// When a channel that is not created on the server yet is created.
public struct ChatChannelCreation: Hashable, Sendable, CustomStringConvertible {
    /// The name of the creation strategy.
    public let rawValue: String
    /// Optional preloaded members shown in the header and empty state before the channel is created.
    public let members: [ChatUser]

    init(rawValue: String, members: [ChatUser] = []) {
        self.rawValue = rawValue
        self.members = members
    }

    public var description: String {
        rawValue
    }

    var createsOnFirstMessage: Bool {
        rawValue == Self.onFirstMessage.rawValue
    }
}

public extension ChatChannelCreation {
    /// The channel is created when it is opened.
    static let onOpen = Self(rawValue: "onOpen")

    /// A channel is created when the first message is sent, without preloaded members.
    static let onFirstMessage = Self(rawValue: "onFirstMessage")

    /// A channel is created when the first message is sent, so opening it creates nothing.
    ///
    /// An existing channel with the same members is opened instead.
    /// Until the first message is sent, the channel view shows the composer without messages.
    ///
    /// - Parameter members: Preloaded members shown in the header and empty state before
    ///   the channel is created. Any member not provided is looked up from the local data store.
    static func onFirstMessage(members: [ChatUser]) -> Self {
        Self(rawValue: "onFirstMessage", members: members)
    }
}

/// The state of loading the channel of a ``ChatChannelViewModel``.
///
/// More states may be added in later versions, so compare with the constants, such as `channelLoadingState == .loading`,
/// instead of assuming these are all of them.
public struct ChatChannelLoadingState: Hashable, Sendable, CustomStringConvertible {
    /// The name of the state.
    public let rawValue: String

    init(rawValue: String) {
        self.rawValue = rawValue
    }

    public var description: String {
        rawValue
    }
}

public extension ChatChannelLoadingState {
    /// The channel is loading.
    static let loading = Self(rawValue: "loading")
    /// The channel is loaded.
    static let loaded = Self(rawValue: "loaded")
    /// The channel couldn't be loaded. It can be loaded again with ``ChatChannelViewModel/loadChannel()``.
    static let failed = Self(rawValue: "failed")
    /// The channel is not created yet: it is created when the first message is sent.
    static let uncreated = Self(rawValue: "uncreated")
}
