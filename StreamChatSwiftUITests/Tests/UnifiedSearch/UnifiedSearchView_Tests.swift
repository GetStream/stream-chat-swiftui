//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
@testable import StreamChat
@testable import StreamChatCommonUI
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class UnifiedSearchView_Tests: StreamChatTestCase {
    private let size = CGSize(width: 402, height: 812)
    private let largeTextSize = CGSize(width: 402, height: 2600)
    private var controller: ChatUnifiedSearchController_Mock!
    private var unifiedSearch: UnifiedSearch_Mock!
    private var viewModel: UnifiedSearchViewModel!
    // Requests which must stay in flight until the end of the test wait for it.
    private let pendingGate = Gate()

    override func setUp() {
        super.setUp()
        streamChat?.utils.messageTimestampFormatter = FixedMessageTimestampFormatter()
        controller = .mock(client: chatClient)
        unifiedSearch = controller.unifiedSearch
        viewModel = UnifiedSearchViewModel(
            controller: controller,
            config: UnifiedSearchConfig(sections: [.users, .channels, .messages])
        )
    }

    override func tearDown() {
        let pendingGate = pendingGate
        Task { await pendingGate.open() }
        viewModel = nil
        unifiedSearch = nil
        controller = nil
        super.tearDown()
    }

    // MARK: - States

    func test_unifiedSearchView_emptyQuery() {
        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_loading() {
        let pendingGate = pendingGate
        unifiedSearch.searchHandler = { _ in
            await pendingGate.wait()
            return .mock()
        }

        viewModel.searchText = "Mateo"

        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_results() async {
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))

        AssertSnapshot(makeView(), size: size)
    }

    @available(iOS 15, *)
    func test_unifiedSearchView_results_withCustomHighlightText() async {
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))

        let view = makeView()
            .searchHighlightText { segment in
                var text = AttributedString(segment.text)
                if segment.isMatch {
                    text.foregroundColor = .blue
                    text.inlinePresentationIntent = .stronglyEmphasized
                }
                return text
            }

        AssertSnapshot(view, variants: [.defaultLight, .defaultDark], size: size)
    }

    @available(iOS 15, *)
    func test_unifiedSearchMessageItem_highlightsMatchedTermsInPreviewAndQueryInTitles() {
        let recorded = Recorder<UnifiedSearchTextHighlighter.Segment>()
        let author = ChatUser.mock(id: "testing-bot", name: "TestingBot")
        let channel = ChatChannel.mock(cid: .unique, name: "TestingRoom", memberCount: 3)
        let result = UnifiedSearchMessageResult(
            message: .mock(id: "message-0", cid: channel.cid, text: "Test well-tested testimonial", author: author),
            channel: channel,
            matchedTerms: ["test", "tested"]
        )

        showView(
            UnifiedSearchMessageItem(
                factory: DefaultViewFactory.shared,
                messageResult: result,
                query: "Testing",
                channelName: channel.name
            )
            .searchHighlightText { segment in
                recorded.values.append(segment)
                return AttributedString(segment.text)
            },
            size: size
        )

        let matched = Set(recorded.values.filter(\.isMatch).map(\.text))
        let unmatched = Set(recorded.values.filter { !$0.isMatch }.map(\.text))
        XCTAssertEqual(matched, ["Testing", "Test", "tested"])
        XCTAssertTrue(unmatched.contains("Bot"))
        XCTAssertTrue(unmatched.contains("Room"))
        XCTAssertTrue(unmatched.contains(" testimonial"))
    }

    @available(iOS 15, *)
    func test_unifiedSearchMessageItem_whenMatchedTermsIsEmpty_fallsBackToQuery() {
        let recorded = Recorder<UnifiedSearchTextHighlighter.Segment>()
        let author = ChatUser.mock(id: "elena", name: "Elena Barros")
        let channel = ChatChannel.mock(cid: .unique, name: "SDK Design", memberCount: 3)
        let result = UnifiedSearchMessageResult(
            message: .mock(id: "message-0", cid: channel.cid, text: "Testing fallback preview", author: author),
            channel: channel,
            matchedTerms: []
        )

        showView(
            UnifiedSearchMessageItem(
                factory: DefaultViewFactory.shared,
                messageResult: result,
                query: "Testing",
                channelName: channel.name
            )
            .searchHighlightText { segment in
                recorded.values.append(segment)
                return AttributedString(segment.text)
            },
            size: size
        )

        let matched = Set(recorded.values.filter(\.isMatch).map(\.text))
        let unmatched = Set(recorded.values.filter { !$0.isMatch }.map(\.text))
        XCTAssertEqual(matched, ["Testing"])
        XCTAssertTrue(unmatched.contains(" fallback preview"))
    }

    @available(iOS 15, *)
    func test_unifiedSearchHighlightedText_withDefaultParameters_highlightsMatchedTermsAndRespectsModifier() {
        let recorded = Recorder<UnifiedSearchTextHighlighter.Segment>()

        showView(
            UnifiedSearchHighlightedText(
                text: "Party in the city",
                query: "parties",
                matchedTerms: ["party"]
            )
            .searchHighlightText { segment in
                recorded.values.append(segment)
                return AttributedString(segment.text)
            },
            size: size
        )

        let matched = Set(recorded.values.filter(\.isMatch).map(\.text))
        let unmatched = Set(recorded.values.filter { !$0.isMatch }.map(\.text))
        XCTAssertEqual(matched, ["Party"])
        XCTAssertEqual(unmatched, [" in the city"])
    }

    func test_unifiedSearchView_results_whenOneToOneChannelHasNoName() async {
        let currentUser: ChatChannelMember = .mock(id: chatClient.currentUserId!, name: "Leia Organa")
        let mateo = ChatUser.mock(id: "mateo", name: "Mateo Alvarez", imageURL: imageURL("vader"))
        let mateoMember: ChatChannelMember = .mock(id: mateo.id, name: mateo.name, imageURL: mateo.imageURL)
        let oneToOne = ChatChannel.mock(
            cid: ChannelId(type: .messaging, id: "leia-and-mateo"),
            name: nil,
            lastActiveMembers: [currentUser, mateoMember],
            memberCount: 2
        )
        let message = UnifiedSearchMessageResult.mock(
            message: .mock(id: "message-0", cid: oneToOne.cid, text: "Mateo shared the Q4 numbers", author: mateo),
            channel: oneToOne
        )
        await search("Mateo", results: .mock(messages: .mock(items: [message]), channels: .mock(items: [oneToOne])))

        AssertSnapshot(makeView(), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_results_whenChannelIsDirectChatAndMessageIsSystemMessage() async {
        let currentUser: ChatChannelMember = .mock(id: chatClient.currentUserId!, name: "Leia Organa")
        let mateo: ChatChannelMember = .mock(id: "mateo", name: "Mateo Alvarez", imageURL: imageURL("vader"), isOnline: true)
        let directChat = ChatChannel.mock(
            cid: ChannelId(type: .messaging, id: "!members-mateo"),
            name: "Mateo Alvarez",
            lastActiveMembers: [currentUser, mateo],
            memberCount: 2
        )
        let farewell = channel(name: "Mateo's Farewell", memberCount: 12)
        let systemMessage = UnifiedSearchMessageResult.mock(
            message: .mock(
                id: "message-system",
                cid: farewell.cid,
                text: "Mateo Alvarez joined the channel",
                type: .system,
                author: mateo,
                createdAt: Date(timeIntervalSince1970: 2)
            ),
            channel: farewell
        )
        await search(
            "Mateo",
            results: .mock(
                messages: .mock(items: messages(count: 2).items + [systemMessage]),
                channels: .mock(items: [farewell, directChat])
            )
        )

        AssertSnapshot(makeView(), variants: [.defaultLight, .defaultDark], size: size)
    }

    func test_unifiedSearchView_results_accessibilityExtraExtraExtraLarge() async {
        await search("Mateo", results: .mock(messages: messages(count: 3, hasMoreItems: true), channels: channels))

        let view = UnifiedSearchView(viewModel: self.viewModel, onCancel: {})
            .environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)
            .applySize(largeTextSize)

        AssertSnapshot(view, variants: [.defaultLight], size: largeTextSize)
    }

    func test_unifiedSearchView_results_inTheOrderOfTheConfig() async {
        viewModel = UnifiedSearchViewModel(
            controller: controller,
            config: UnifiedSearchConfig(sections: [.messages, .users, .channels])
        )

        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))

        AssertSnapshot(makeView(), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_results_whenUsersAreDisabled() async {
        viewModel = UnifiedSearchViewModel(controller: controller, config: UnifiedSearchConfig())

        await search("Mateo", results: .mock(messages: messages(count: 8), channels: channels))

        AssertSnapshot(makeView(), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_noResults() async {
        await search("Mateoo", results: .mock(messages: .mock(), users: .mock(), channels: .mock()))

        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_noResults_longQuery() async {
        await search(
            "A search query long enough to wrap the title over several lines",
            results: .mock(messages: .mock(), users: .mock(), channels: .mock())
        )

        AssertSnapshot(makeView(), variants: [.defaultLight, .rightToLeftLayout], size: size)
    }

    func test_unifiedSearchView_requestFailed() async {
        unifiedSearch.searchResult = .failure(ClientError("Offline"))
        viewModel.searchText = "Mateo"
        await waitUntil(viewModel.$viewState) { $0 != .loading }

        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_sectionFailed() async {
        await search(
            "Mateo",
            results: .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                users: users,
                channels: channels
            )
        )

        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_sectionFailed_whenTheErrorCannotBeRetried() async {
        await search(
            "Mateo",
            results: .mock(
                messages: .mock(error: .init(code: .internalError, message: "Internal")),
                users: users,
                channels: channels
            )
        )

        AssertSnapshot(makeView(), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_queryTooLong() async {
        await search(
            "Mateo said the Q4 numbers are in the deck we shared on Monday with the growth team",
            results: .mock(messages: messages(count: 3), users: users, channels: channels)
        )

        AssertSnapshot(makeView(), size: size)
    }

    // MARK: - Opening

    func test_unifiedSearchView_results_whenTheChannelOfAResultFailsToLoad() async {
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))
        viewModel.opening = .failed(retry: {})

        AssertSnapshot(makeView(), variants: [.defaultLight, .defaultDark], size: size)
    }

    func test_selectionOpeningState_isTheOneOfTheOpening() {
        XCTAssertNil(viewModel.openingState)

        viewModel.opening = .loading
        XCTAssertEqual(viewModel.openingState, .loading)

        viewModel.opening = .failed(retry: {})
        XCTAssertEqual(viewModel.openingState, .failed)
    }

    func test_openingSnackBar_textsOfTheStates() {
        let loading = UnifiedSearchOpeningSnackBar(options: UnifiedSearchOpeningViewOptions(state: .loading, onDismiss: {}))
        let failed = UnifiedSearchOpeningSnackBar(
            options: UnifiedSearchOpeningViewOptions(state: .failed, onRetry: {}, onDismiss: {})
        )

        XCTAssertEqual(loading.snackBar.text, "Opening…")
        XCTAssertTrue(loading.snackBar.showsSpinner)
        XCTAssertNil(loading.snackBar.action)
        XCTAssertEqual(failed.snackBar.text, "Couldn't open")
        XCTAssertFalse(failed.snackBar.showsSpinner)
        XCTAssertEqual(failed.snackBar.action?.title, "Try again")
    }

    func test_selectionCancelTask_hidesTheOpeningState() {
        viewModel.opening = .loading

        viewModel.cancelOpening()

        XCTAssertNil(viewModel.opening)
    }

    // MARK: - See All

    func test_unifiedSearchSectionListView_messages_loadingMore() async {
        let pendingGate = pendingGate
        unifiedSearch.loadMoreHandler = { _, _ in
            await pendingGate.wait()
            return .mock()
        }
        await search("Mateo", results: .mock(messages: messages(count: 8, hasMoreItems: true)))

        AssertSnapshot(makeSectionListView(.messages), size: size)
    }

    // Each appearance is its own test, since the list hides its snack bar when it disappears.
    func test_unifiedSearchSectionListView_messages_loadMoreFailed() async {
        await failToLoadMoreMessages()

        AssertSnapshot(makeSectionListView(.messages), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchSectionListView_messages_loadMoreFailed_dark() async {
        await failToLoadMoreMessages()

        AssertSnapshot(makeSectionListView(.messages), variants: [.defaultDark], size: size)
    }

    func test_unifiedSearchSectionListView_messages_loadMoreFailed_afterTheSnackBarHides() async {
        await failToLoadMoreMessages()
        viewModel.snackBarText = nil

        AssertSnapshot(makeSectionListView(.messages), variants: [.defaultLight, .defaultDark], size: size)
    }

    func test_unifiedSearchSectionListView_users() async {
        await search("Mateo", results: .mock(users: users))

        AssertSnapshot(makeSectionListView(.users), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchSectionListView_channels() async {
        await search("Mateo", results: .mock(channels: channels))

        AssertSnapshot(makeSectionListView(.channels), variants: [.defaultLight], size: size)
    }

    // MARK: - Custom Sections

    func test_unifiedSearchView_results_withTopSection() async {
        let tasksViewModel = makeTasksViewModel()
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))

        AssertSnapshot(makeTasksView(tasksViewModel), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_topSection_whenTheBuiltInSectionsAreEmpty() async {
        let tasksViewModel = makeTasksViewModel()
        await search("Mateo", results: .mock(messages: .mock(), users: .mock(), channels: .mock()))

        AssertSnapshot(makeTasksView(tasksViewModel), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_topSection_whileTheNextSearchLoads() async {
        let tasksViewModel = makeTasksViewModel()
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))
        let pendingGate = pendingGate
        unifiedSearch.searchHandler = { _ in
            await pendingGate.wait()
            return .mock()
        }

        viewModel.searchText = "Mateo R"

        AssertSnapshot(makeTasksView(tasksViewModel), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_topSection_whenTheRequestFailed() async {
        let tasksViewModel = makeTasksViewModel()
        unifiedSearch.searchResult = .failure(ClientError("Offline"))
        viewModel.searchText = "Mateo"
        await waitUntil(viewModel.$viewState) { $0 == .failed }

        AssertSnapshot(makeTasksView(tasksViewModel), variants: [.defaultLight], size: size)
    }

    func test_customSections_onChannelSelected_whenInSplitView_usesTheSplitViewHandler() async {
        let factory = CustomSectionsOptionsRecorderFactory()
        let selected = Recorder<ChannelId>()
        let channel = channel(name: "Team Mateo", memberCount: 5)
        await search("Mateo", results: .mock(channels: .mock(items: [channel])))
        showView(
            UnifiedSearchResultsView(
                factory: factory,
                searchText: "Mateo",
                viewModel: self.viewModel,
                onChannelSelected: { selected.values.append($0.channel.cid) }
            ),
            size: size
        )

        factory.options?.onChannelSelected(ChannelSelectionInfo(channel: channel, message: nil, searchType: .channels))

        XCTAssertEqual(selected.values, [channel.cid])
    }

    func test_customSections_onChannelSelected_whenInNavigationStack_pushesTheChannel() async {
        let factory = CustomSectionsOptionsRecorderFactory()
        let willPush = Recorder<ChannelId>()
        let pushed = expectation(description: "The channel is pushed")
        let channel = channel(name: "Team Mateo", memberCount: 5)
        await search("Mateo", results: .mock(channels: .mock(items: [channel])))
        showView(
            NavigationContainerView(embedInNavigationView: true) {
                UnifiedSearchResultsView(
                    factory: factory,
                    searchText: "Mateo",
                    viewModel: self.viewModel,
                    onChannelWillBePushed: { willPush.values.append($0.channel.cid) },
                    onPushedViewChange: { isPushed in
                        if isPushed { pushed.fulfill() }
                    }
                )
            },
            size: size
        )

        factory.options?.onChannelSelected(ChannelSelectionInfo(channel: channel, message: nil, searchType: .channels))

        XCTAssertEqual(willPush.values, [channel.cid])
        await fulfillment(of: [pushed], timeout: defaultTimeout)
    }

    // MARK: - Channel List

    func test_unifiedSearchResultsView_results() async {
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))

        let view = NavigationContainerView(embedInNavigationView: true) {
            UnifiedSearchResultsView(searchText: "Mateo", viewModel: self.viewModel)
        }
        .applySize(size)

        AssertSnapshot(view, variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchResultsView_whenTheSearchTextChanges_searchesEachText() async {
        let source = SearchTextSource()
        source.text = "Ma"
        showView(SearchTextSourceView(source: source, viewModel: viewModel), size: size)
        await waitUntil(viewModel.$searchText) { $0 == "Ma" }

        source.text = "Mate"
        await waitUntil(viewModel.$searchText) { $0 == "Mate" }
        source.text = "Mateo"

        await waitUntil(viewModel.$searchText) { $0 == "Mateo" }
    }

    func test_unifiedSearchResultsView_whenTheSearchTextIsOverTheLimit_searchesTheCappedTextOnce() async {
        let text = String(repeating: "a", count: UnifiedSearchQuery.maximumTextLength + 10)
        let cappedText = UnifiedSearchViewModel.cappedSearchText(text)
        let source = SearchTextSource()
        source.text = text
        var cappedTextSetCount = 0
        let cancellable = viewModel.$searchText
            .filter { $0 == cappedText }
            .sink { _ in
                cappedTextSetCount += 1
                // Setting the text again would never return to the run loop, so the test would hang instead of failing.
                if cappedTextSetCount > 1 {
                    source.text = cappedText
                }
            }

        showView(SearchTextSourceView(source: source, viewModel: viewModel), size: size)
        try? await Task.sleep(nanoseconds: 300_000_000)

        XCTAssertEqual(cappedTextSetCount, 1)
        XCTAssertEqual(viewModel.searchText, cappedText)
        cancellable.cancel()
    }

    // MARK: - Helpers

    private func makeTasksViewModel() -> TasksSearchViewModel {
        let tasksViewModel = TasksSearchViewModel(
            controller: controller,
            config: UnifiedSearchConfig(sections: [.users, .channels, .messages])
        )
        tasksViewModel.tasks = ["Plan the farewell", "Send the Q4 deck"]
        viewModel = tasksViewModel
        return tasksViewModel
    }

    private func makeTasksView(_ viewModel: TasksSearchViewModel) -> some View {
        UnifiedSearchView(viewFactory: TopSectionViewFactory(), viewModel: viewModel, onCancel: {})
            .applySize(size)
    }

    private func makeView() -> some View {
        UnifiedSearchView(viewModel: self.viewModel, onCancel: {})
            .applySize(size)
    }

    private func makeSectionListView(_ section: UnifiedSearchEntity) -> some View {
        NavigationContainerView(embedInNavigationView: true) {
            UnifiedSearchEntityResultsView(factory: DefaultViewFactory.shared, viewModel: self.viewModel, entity: section)
        }
        .applySize(size)
    }

    private func waitUntil<P: Publisher>(
        _ publisher: P,
        _ isExpected: @escaping (P.Output) -> Bool
    ) async where P.Failure == Never {
        let expectation = expectation(description: "The published value is the expected one")
        let cancellable = publisher.first(where: isExpected).sink { _ in expectation.fulfill() }
        await fulfillment(of: [expectation], timeout: defaultTimeout)
        cancellable.cancel()
    }

    private func failToLoadMoreMessages() async {
        unifiedSearch.loadMoreResult = .failure(UnifiedSearchSectionError(code: .backendTimeout, message: "Timeout"))
        await search("Mateo", results: .mock(messages: messages(count: 3, hasMoreItems: true)))
        viewModel.loadMore(.messages)
        await waitUntil(viewModel.$loadingMoreSections) { !$0.contains(.messages) }
    }

    private func search(_ text: String, results: UnifiedSearchResults) async {
        unifiedSearch.searchResult = .success(results)
        viewModel.searchText = text
        await waitUntil(viewModel.$viewState) { $0 != .loading }
    }

    private var users: UnifiedSearchSection<ChatUser> {
        .mock(
            items: [
                .mock(id: "mateo", name: "Mateo Alvarez", imageURL: imageURL("vader")),
                .mock(id: "mateo.ruiz", name: "Mateo Ruiz", imageURL: imageURL("chewbacca")),
                .mock(id: "mbianchi", name: "Mateo Bianchi")
            ],
            hasMoreItems: true
        )
    }

    private var channels: UnifiedSearchSection<ChatChannel> {
        .mock(
            items: [
                channel(name: "Mateo's Farewell", memberCount: 12),
                channel(name: "Team Mateo", memberCount: 5)
            ]
        )
    }

    private func channel(name: String, memberCount: Int) -> ChatChannel {
        .mock(
            cid: .unique,
            name: name,
            lastActiveMembers: [
                .mock(id: .unique, name: "Elena Barros", imageURL: imageURL("r2")),
                .mock(id: .unique, name: "Maya Ross"),
                .mock(id: .unique, name: "Wesley Lau", imageURL: imageURL("vader")),
                .mock(id: .unique, name: "Lina Park", imageURL: imageURL("chewbacca"))
            ],
            memberCount: memberCount
        )
    }

    private func messages(count: Int, hasMoreItems: Bool = false) -> UnifiedSearchSection<UnifiedSearchMessageResult> {
        let elena = ChatUser.mock(id: "elena", name: "Elena Barros", imageURL: imageURL("r2"))
        let maya = ChatUser.mock(id: "maya", name: "Maya Ross", imageURL: imageURL("chewbacca"))
        let wesley = ChatUser.mock(id: "wesley", name: "Wesley Lau", imageURL: imageURL("vader"))
        let lina = ChatUser.mock(id: "lina", name: "Lina Park")
        let teamMateo = ChatChannel.mock(cid: .unique, name: "Team Mateo", memberCount: 5)
        let sdkDesign = ChatChannel.mock(cid: .unique, name: "SDK Design", memberCount: 8)
        let farewell = ChatChannel.mock(cid: .unique, name: "Mateo's Farewell", memberCount: 12)
        let all: [(ChatUser, ChatChannel, String)] = [
            (elena, directChat(with: elena), "Mateo shared the Q4 numbers in the deck"),
            (maya, teamMateo, "Can you ask Mateo about the launch date?"),
            (wesley, directChat(with: wesley), "Pairing with Mateo on the crash fix today"),
            (lina, sdkDesign, "The specs from Mateo are in the Figma file"),
            (maya, teamMateo, "The team of Mateo owns the onboarding flow for the new app"),
            (elena, directChat(with: elena), "Mateo said the venue is booked"),
            (wesley, farewell, "Who's collecting for the gift for Mateo?"),
            (lina, directChat(with: lina), "Mateo, can you review the draft?")
        ]
        let items = all.prefix(count).enumerated().map { index, item in
            UnifiedSearchMessageResult.mock(
                message: .mock(
                    id: "message-\(index)",
                    cid: item.1.cid,
                    text: item.2,
                    author: item.0,
                    createdAt: Date(timeIntervalSince1970: TimeInterval(index))
                ),
                channel: item.1
            )
        }
        return .mock(items: items, hasMoreItems: hasMoreItems)
    }

    private func directChat(with user: ChatUser) -> ChatChannel {
        ChatChannel.mock(cid: ChannelId(type: .messaging, id: "!members-\(user.id)"), name: user.name, memberCount: 2)
    }

    private func imageURL(_ name: String) -> URL? {
        URL(string: "https://example.com/\(name).png")
    }

    func test_destinationView_forThreadReply_forwardsThreadReplyNavigationThroughMakeChannelDestination() {
        let channel = ChatChannel.mock(cid: .unique, name: "Team Mateo")
        let reply = ChatMessage.mock(id: .unique, cid: channel.cid, text: "Thread reply", parentMessageId: .unique)

        // Ensure UnifiedSearchDestinationView uses options.threadReplyNavigation rather than Utils.unifiedSearchConfig.
        streamChat?.utils.unifiedSearchConfig.opensThreadRepliesDirectly = false
        let directFactory = ChannelDestinationRecorderFactory()
        let directOptions = UnifiedSearchDestinationOptions(
            messageDestination: UnifiedSearchMessageDestinationOptions(
                message: reply,
                channel: channel,
                isInSplitView: false,
                threadReplyNavigation: .threadDirectly
            )
        )
        _ = UnifiedSearchDestinationView(factory: directFactory, options: directOptions).body
        XCTAssertEqual(directFactory.openedSelections.values.map(\.message?.id), [reply.id])
        XCTAssertEqual(directFactory.openedSelections.values.map(\.threadReplyNavigation), [.threadDirectly])

        streamChat?.utils.unifiedSearchConfig.opensThreadRepliesDirectly = true
        let channelFirstFactory = ChannelDestinationRecorderFactory()
        let channelFirstOptions = UnifiedSearchDestinationOptions(
            messageDestination: UnifiedSearchMessageDestinationOptions(
                message: reply,
                channel: channel,
                isInSplitView: false,
                threadReplyNavigation: .channelThenThread
            )
        )
        _ = UnifiedSearchDestinationView(factory: channelFirstFactory, options: channelFirstOptions).body
        XCTAssertEqual(channelFirstFactory.openedSelections.values.map(\.message?.id), [reply.id])
        XCTAssertEqual(channelFirstFactory.openedSelections.values.map(\.threadReplyNavigation), [.channelThenThread])
    }
}

private final class ChannelDestinationRecorderFactory: ViewFactory {
    typealias ChannelDestination = EmptyView

    @Injected(\.chatClient) var chatClient
    var styles = RegularStyles()
    let openedSelections = Recorder<ChannelSelectionInfo>()

    func makeChannelDestination(options: ChannelDestinationOptions) -> @MainActor (ChannelSelectionInfo) -> EmptyView {
        let openedSelections = openedSelections
        return { selection in
            openedSelections.values.append(selection)
            return EmptyView()
        }
    }
}

@MainActor private final class CustomSectionsOptionsRecorderFactory: ViewFactory {
    @Injected(\.chatClient) var chatClient
    var styles = RegularStyles()
    var options: UnifiedSearchCustomSectionsViewOptions?

    func makeUnifiedSearchContentView(options: UnifiedSearchContentViewOptions) -> some View {
        UnifiedSearchContentView(factory: self, options: options, top: { sections in
            self.options = sections
            return EmptyView()
        }, bottom: { _ in
            EmptyView()
        })
    }
}

@MainActor private final class Recorder<Value> {
    var values = [Value]()
}

private final class TopSectionViewFactory: ViewFactory {
    @Injected(\.chatClient) var chatClient
    var styles = RegularStyles()

    func makeUnifiedSearchContentView(options: UnifiedSearchContentViewOptions) -> some View {
        UnifiedSearchContentView(factory: self, options: options, top: { sections in
            TasksSection(query: sections.query, viewModel: sections.viewModel)
        }, bottom: { _ in
            EmptyView()
        })
    }
}

@MainActor private final class TasksSearchViewModel: UnifiedSearchViewModel {
    @Published var tasks: [String] = []

    override func search() {
        super.search()
        hasCustomSectionResults = !tasks.isEmpty
    }
}

private struct TasksSection: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    let query: String
    @ObservedObject var viewModel: UnifiedSearchViewModel

    var body: some View {
        if let tasks = (viewModel as? TasksSearchViewModel)?.tasks, !tasks.isEmpty {
            UnifiedSearchSectionHeader(entity: "tasks", title: "Tasks", onShowAllResults: nil)
            ForEach(tasks, id: \.self) { task in
                Text("\(task) for \(query)")
                    .font(fonts.body)
                    .foregroundColor(Color(colors.textPrimary))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(tokens.spacingMd)
            }
        }
    }
}

private final class FixedMessageTimestampFormatter: MessageTimestampFormatter {
    private let texts = ["14:20", "Yesterday", "Mon", "12 Nov", "7 Nov", "5 Nov", "3 Nov", "28 Oct"]

    func format(_ date: Date) -> String {
        let index = Int(date.timeIntervalSince1970)
        return texts.indices.contains(index) ? texts[index] : ""
    }
}

@MainActor private final class SearchTextSource: ObservableObject {
    @Published var text = ""
}

private struct SearchTextSourceView: View {
    @ObservedObject var source: SearchTextSource
    let viewModel: UnifiedSearchViewModel

    var body: some View {
        UnifiedSearchResultsView(searchText: source.text, viewModel: viewModel)
    }
}
