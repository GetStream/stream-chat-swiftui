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
    private var pendingChannelMessageId: String?
    private var hasAppeared = false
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
    private var initialMessageId: MessageId?
    private var initialParentId: MessageId?
    private var skipsInitialThreadNavigation = false

    private var messageListAppeared = false
    private var synchronizingChannel = false
    private var pendingThreadController: ChatMessageController?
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
    @Published private(set) var channelLoadingFailed = false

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
                    && channel?.isFrozen == false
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

    @Published var sentInChannelSelection: ChannelSelectionInfo?
    @Published var sentInChannelShown = false {
        didSet {
            if !sentInChannelShown {
                sentInChannelSelection = nil
            }
        }
    }

    @Published public var shouldShowInlineTypingIndicator = false
    @Published public var shouldShowNavigationBarTypingIndicator = false
    @Published public var scrollPosition: String?
    @Published public private(set) var loadingNextMessages: Bool = false
    @Published public var firstUnreadMessageId: String? {
        didSet {
            if oldValue != nil && firstUnreadMessageId == nil && (channel?.unreadCount.messages ?? 0) > 0 {
                markChannelRead()
            }
        }
    }

    @Published public var reactionsDetailMessage: ChatMessage?

    // A boolean value indicating if the user marked a message as unread
    // in the current session of the channel. If it is true,
    // it should not call markRead() in any scenario.
    public var currentUserMarkedMessageUnread: Bool = false {
        didSet {
            if currentUserMarkedMessageUnread {
                throttler.cancel()
            }
            updateOpenChannelUnreadState()
        }
    }

    // True while waiting for the response of a mark read request sent by the view model.
    private var isMarkingRead = false

    // A message the user marked as unread keeps the jump-to-unread button available,
    // so the message list must not treat the channel as readable.
    var canMarkReadInMessageList: Bool {
        canMarkRead && !currentUserMarkedMessageUnread
    }

    @Published public private(set) var channel: ChatChannel?

    /// A Boolean value indicating whether this view model is displaying a deferred channel
    /// that has not yet been created on the backend.
    public var isChannelUncreated: Bool {
        channel == nil && channelController.createsChannelOnFirstMessage && !channelController.isChannelCreated
    }

    private var uncreatedChannelMembers: [ChatUser] = []

    var uncreatedChannelTitle: String {
        if let name = channelController.channelQuery.name, !name.isEmpty {
            return name
        }
        let otherMembers = resolvedUncreatedChannelOtherMembers
        if !otherMembers.isEmpty {
            return otherMembers.map { $0.name ?? $0.id }.joined(separator: ", ")
        }
        let otherIds = channelController.channelQuery.memberIds
            .subtracting([chatClient.currentUserId].compactMap { $0 })
            .sorted()
        return otherIds.joined(separator: ", ")
    }

    var uncreatedChannelSubtitle: String {
        let query = channelController.channelQuery
        let memberIds = query.memberIds
        let isDirectMessage = query.cid == nil && (query.name?.isEmpty ?? true) && memberIds.count <= 2
        if isDirectMessage, let otherMember = resolvedUncreatedChannelOtherMembers.first {
            if otherMember.isOnline {
                return L10n.Message.Title.online
            } else if let lastActiveAt = otherMember.lastActiveAt,
                      let timeAgo = DateUtils.timeAgo(relativeTo: lastActiveAt) {
                return timeAgo
            } else {
                return L10n.Message.Title.offline
            }
        }
        guard !memberIds.isEmpty else { return "" }
        return L10n.Message.Title.group(memberIds.count, 0)
    }

    var uncreatedChannelAvatarInfo: (
        url: URL?,
        stackedPlaceholders: [(url: URL?, initials: String)],
        memberCount: Int,
        isDirectMessage: Bool,
        indicator: AvatarIndicator
    ) {
        let query = channelController.channelQuery
        let otherMembers = resolvedUncreatedChannelOtherMembers
        let memberCount = max(query.memberIds.count, otherMembers.count)
        let isDirectMessage = query.cid == nil && (query.name?.isEmpty ?? true) && memberCount <= 2
        let placeholders = otherMembers.map { ($0.imageURL, UserAvatar.initials(from: $0.name ?? "")) }
        let indicator: AvatarIndicator = isDirectMessage && otherMembers.first?.isOnline == true ? .online : .none
        return (
            url: query.imageURL,
            stackedPlaceholders: placeholders,
            memberCount: memberCount,
            isDirectMessage: isDirectMessage,
            indicator: indicator
        )
    }

    private var resolvedUncreatedChannelOtherMembers: [ChatUser] {
        let currentUserId = chatClient.currentUserId
        let byId = Dictionary(
            uncreatedChannelMembers.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let otherIds = channelController.channelQuery.memberIds
            .subtracting([currentUserId].compactMap { $0 })
            .sorted()
        let resolvedFromQuery = otherIds.compactMap { id in
            byId[id] ?? channelController.dataStore.user(id: id)
        }
        if !resolvedFromQuery.isEmpty {
            return resolvedFromQuery
        }
        return uncreatedChannelMembers.filter { $0.id != currentUserId }
    }

    public var isMessageThread: Bool {
        messageController != nil
    }
            
    public init(
        channelController: ChatChannelController,
        messageController: ChatMessageController? = nil,
        scrollToMessage: ChatMessage? = nil
    ) {
        self.channelController = channelController
        channelDataSource = Self.makeDataSource(
            channelController: channelController,
            messageController: messageController
        )
        finishInit(
            messageController: messageController,
            scrollToMessage: scrollToMessage,
            skipsInitialThreadNavigation: false
        )
    }

    init(
        channelController: ChatChannelController,
        messageController: ChatMessageController? = nil,
        scrollToMessage: ChatMessage? = nil,
        skipsInitialThreadNavigation: Bool,
        uncreatedChannelMembers: [ChatUser] = []
    ) {
        self.channelController = channelController
        self.uncreatedChannelMembers = uncreatedChannelMembers
        channelDataSource = Self.makeDataSource(
            channelController: channelController,
            messageController: messageController
        )
        finishInit(
            messageController: messageController,
            scrollToMessage: scrollToMessage,
            skipsInitialThreadNavigation: skipsInitialThreadNavigation
        )
    }

    private static func makeDataSource(
        channelController: ChatChannelController,
        messageController: ChatMessageController?
    ) -> ChannelDataSource {
        if let messageController {
            messageController.synchronize()
            return MessageThreadDataSource(
                channelController: channelController,
                messageController: messageController
            )
        }
        return ChatChannelDataSource(controller: channelController)
    }

    private func finishInit(
        messageController: ChatMessageController?,
        scrollToMessage: ChatMessage?,
        skipsInitialThreadNavigation: Bool
    ) {
        self.skipsInitialThreadNavigation = skipsInitialThreadNavigation
        if let messageController {
            self.messageController = messageController
            let scrollToReplyId = scrollToMessage?.parentMessageId == messageController.messageId
                ? scrollToMessage?.messageId
                : nil
            initialMessageId = messageCachingUtils.jumpToReplyId ?? scrollToReplyId
            messageCachingUtils.jumpToReplyId = nil
        } else {
            initialMessageId = scrollToMessage?.messageId
            initialParentId = skipsInitialThreadNavigation ? nil : scrollToMessage?.parentMessageId
            let shouldSync = InjectedValues[\.utils].shouldSyncChannelControllerOnAppear(channelController)
            if shouldSync {
                synchronizeChannel()
            }
        }
        channelDataSource.delegate = self
        messages = channelDataSource.messages
        channel = channelController.channel
              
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

    func synchronizeChannel() {
        guard !synchronizingChannel else { return }
        synchronizingChannel = true
        channelLoadingFailed = false
        channelController.synchronize { [weak self] error in
            guard let self else { return }
            synchronizingChannel = false
            if error != nil, channel == nil {
                if !isChannelUncreated {
                    channelLoadingFailed = true
                }
                return
            }
            navigateToInitialMessageIfNeeded()
        }
    }

    func onMessageListAppear() {
        messageListAppeared = true
        // Clear a newest-message scroll target written before MessageListView mounted,
        // since SwiftUI's onChange(of: scrolledId) does not fire for an initial value.
        if initialMessageId == nil, scrolledId == messages.first?.messageId {
            scrolledId = nil
        }
        navigateToInitialMessageIfNeeded()
    }

    private func navigateToInitialMessageIfNeeded() {
        guard isActive, channel != nil, let initialMessageId else { return }
        if let initialParentId {
            openThread(parentId: initialParentId, replyId: initialMessageId, waitForFirstPage: synchronizingChannel)
            return
        }

        // A first-page response replaces the messages loaded by a concurrent jump.
        guard messageListAppeared, !synchronizingChannel else { return }
        if let thread = channelDataSource as? MessageThreadDataSource, thread.isLoadingInitialReplies { return }
        let shouldSkipThreadNavigation = skipsInitialThreadNavigation
        self.initialMessageId = nil
        skipsInitialThreadNavigation = false
        if shouldSkipThreadNavigation {
            _ = jumpToMessage(messageId: initialMessageId, skipThreadNavigation: true)
            return
        }
        scrolledId = initialMessageId
        if isMessageThread {
            highlightMessage(withId: initialMessageId)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                guard self?.scrolledId == initialMessageId else { return }
                self?.scrolledId = nil
            }
        }
    }

    private func openThread(parentId: MessageId, replyId: MessageId?, waitForFirstPage: Bool = false) {
        let parent = messages.first { $0.id == parentId || $0.messageId == parentId }
            ?? channelController.dataStore.message(id: parentId)
        guard parent != nil || !waitForFirstPage else { return }
        initialMessageId = nil
        initialParentId = nil
        pendingThreadController = nil
        if let parent {
            showThread(parent: parent, replyId: replyId)
            return
        }
        guard let cid = channelController.cid else { return }
        let controller = channelController.client.messageController(cid: cid, messageId: parentId)
        pendingThreadController = controller
        controller.synchronize { [weak self] error in
            guard let self, pendingThreadController === controller else { return }
            pendingThreadController = nil
            guard error == nil, let parent = controller.dataStore.message(id: parentId) else {
                showAlertBanner = true
                return
            }
            showThread(parent: parent, replyId: replyId)
        }
    }

    private func showThread(parent: ChatMessage, replyId: MessageId?) {
        threadMessage = parent
        messageCachingUtils.jumpToReplyId = replyId
        threadMessageShown = true
    }

    @objc
    private func selectedMessageThread(notification: Notification) {
        resignFirstResponder()
        guard let parentId = notification.userInfo?[MessageRepliesConstants.threadMessageParentId] as? String else { return }
        let replyId = notification.userInfo?[MessageRepliesConstants.threadMessageReplyId] as? String
        openThread(parentId: parentId, replyId: replyId)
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
        guard let messageId = notification.userInfo?[MessageRepliesConstants.channelMessageMessageId] as? String else { return }
        if let cid = notification.userInfo?[MessageRepliesConstants.channelMessageCid] as? ChannelId {
            guard cid == channelController.cid else { return }
        } else if let message = channelController.dataStore.message(id: messageId), message.cid != channelController.cid {
            return
        }
        resignFirstResponder()
        threadMessageShown = false
        if isActive {
            _ = jumpToMessage(messageId: messageId, skipThreadNavigation: true)
        } else {
            pendingChannelMessageId = messageId
        }
    }

    func openSentInChannel(from notification: Notification) {
        guard isMessageThread, isActive, !sentInChannelShown, let channel else { return }
        guard let messageId = notification.userInfo?[MessageRepliesConstants.channelMessageMessageId] as? String else { return }
        if let cid = notification.userInfo?[MessageRepliesConstants.channelMessageCid] as? ChannelId, cid != channel.cid {
            return
        }
        let message = messages.first { $0.id == messageId || $0.messageId == messageId }
            ?? channelController.dataStore.message(id: messageId)
        guard let message, message.cid == channel.cid else { return }
        resignFirstResponder()
        sentInChannelSelection = ChannelSelectionInfo(
            channel: channel,
            message: message,
            searchType: .messages,
            threadReplyNavigation: .channelOnly
        )
        sentInChannelShown = true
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
        if let first = messages.first {
            if canMarkRead {
                sendReadEventIfNeeded(for: first)
            }
        } else {
            markEmptySoftUnreadChannelReadIfNeeded(requiresActiveApplicationState: false)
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
                scrolledId = nil
                scrollsToUnreadAfterJumpToMessage = true
                channelDataSource.loadPageAroundMessageId(lastReadMessageId) { [weak self] error in
                    if error != nil {
                        self?.scrollsToUnreadAfterJumpToMessage = false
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
                if scrolledId != messageId {
                    scrolledId = messageId
                }
                // Clear scroll ID after 2 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    guard self?.scrolledId == messageId else { return }
                    self?.scrolledId = nil
                }
                highlightMessage(withId: messageId)
                return true
            } else {
                let message = channelController.dataStore.message(id: baseId)
                if let message, let parentMessageId = message.parentMessageId, !isMessageThread, !skipThreadNavigation {
                    openThread(parentId: parentMessageId, replyId: message.messageId)
                    return false
                }
                
                scrolledId = nil
                if loadingMessagesAround {
                    return false
                }
                loadingMessagesAround = true
                channelDataSource.loadPageAroundMessageId(baseId) { [weak self, channelController] error in
                    if error != nil {
                        self?.loadingMessagesAround = false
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
        var scheduledUnreadScroll = false
        if scrollsToUnreadAfterJumpToMessage, let firstUnreadMessageId {
            scrollsToUnreadAfterJumpToMessage = false
            scheduledUnreadScroll = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.scrolledId = firstUnreadMessageId
            }
        }
        
        if scrollsToLatestAfterLoadingFirstPage {
            if channelDataSource.hasLoadedAllNextMessages {
                finishScrollingToLatestAfterLoadingFirstPage()
            }
        } else if !scheduledUnreadScroll && !showScrollToLatestButton && scrolledId == nil && !loadingNextMessages && initialMessageId == nil {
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
        navigateToInitialMessageIfNeeded()
    }
    
    func dataSource(
        channelDataSource: ChannelDataSource,
        didUpdateChannel channel: EntityChange<ChatChannel>,
        channelController: ChatChannelController
    ) {
        let wasSoftUnread = self.channel?.isSoftUnread
        let wasUnread = self.channel?.isUnread
        self.channel = channel.item
        if hasAppeared && isActive && !isMarkingRead && wasSoftUnread == false && channel.item.isSoftUnread {
            currentUserMarkedMessageUnread = true
        } else if wasUnread == true && !channel.item.isUnread {
            currentUserMarkedMessageUnread = false
        }
        checkReadIndicators(for: channel)
        checkTypingIndicator()
        checkHeaderType()
        checkOnlineIndicator()
        checkUnreadCount()
        navigateToInitialMessageIfNeeded()
    }

    public func showReactionOverlay(for view: AnyView) {
        currentSnapshot = utils.snapshotCreator.makeSnapshot(for: view)
    }

    public func showBouncedActionsView(for message: ChatMessage) {
        bouncedActionsViewShown = true
        bouncedMessage = message
    }

    public func deleteMessage(_ message: ChatMessage) {
        guard let cid = message.cid else { return }
        let messageController = chatClient.messageController(cid: cid, messageId: message.id)
        messageController.deleteMessage()
    }

    public func resendMessage(_ message: ChatMessage) {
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
        if !hasAppeared {
            updateOpenChannelUnreadState()
        }
        hasAppeared = true
        setActive()
        messages = channelDataSource.messages
        firstUnreadMessageId = channelDataSource.firstUnreadMessageId
        checkNameChange()
        markEmptySoftUnreadChannelReadIfNeeded()
        navigateToInitialMessageIfNeeded()
        if let pendingChannelMessageId {
            self.pendingChannelMessageId = nil
            DispatchQueue.main.async { [weak self] in
                _ = self?.jumpToMessage(messageId: pendingChannelMessageId, skipThreadNavigation: true)
            }
        }
    }
    
    @objc public func onViewDissappear() {
        guard isActive else { return }
        isActive = false
        messageListAppeared = false
        pendingThreadController = nil
        throttler.cancel()
        if shouldMarkChannelRead {
            markChannelRead()
        }
    }
    
    public func setActive() {
        isActive = true
    }

    open func eventsController(_ controller: EventsController, didReceiveEvent event: Event) {
        if let connectionEvent = event as? ConnectionStatusUpdated,
           connectionEvent.connectionStatus == .connected,
           isChannelUncreated {
            synchronizeChannel()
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
        if !channel.isSoftUnread, let read = channel.read(for: currentUserId), read.lastReadAt > message.createdAt {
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
            self?.markChannelRead()
        }
    }

    private func markEmptySoftUnreadChannelReadIfNeeded(requiresActiveApplicationState: Bool = true) {
        guard hasAppeared,
              isActive,
              messages.isEmpty,
              channel?.isSoftUnread == true,
              shouldMarkChannelRead,
              !requiresActiveApplicationState || UIApplication.shared.applicationState == .active else {
            return
        }
        throttler.execute { [weak self] in
            self?.markChannelRead()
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
        } else if channel.isSoftUnread {
            markEmptySoftUnreadChannelReadIfNeeded()
        }
    }

    private func markChannelRead() {
        isMarkingRead = true
        channelController.markRead { [weak self] _ in
            self?.isMarkingRead = false
        }
    }

    /// The row of the open channel shows its unread state only when the user marked it as unread.
    private func updateOpenChannelUnreadState() {
        guard !isMessageThread else { return }
        let state = utils.openChannelUnreadState
        if currentUserMarkedMessageUnread && state.isSplitViewActive {
            state.markedUnreadCid = channelController.cid
        } else if state.markedUnreadCid != nil && state.markedUnreadCid == channelController.cid {
            state.markedUnreadCid = nil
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
        guard let newestMessageId = messages.first?.messageId else { return }
        if scrolledId == newestMessageId {
            scrolledId = nil
            DispatchQueue.main.async { [weak self] in
                guard self?.scrolledId == nil else { return }
                self?.scrolledId = newestMessageId
            }
        } else {
            scrolledId = newestMessageId
        }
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
