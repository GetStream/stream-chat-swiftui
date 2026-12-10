//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor final class UnifiedSearchViewModel_Tests: StreamChatTestCase {
    private var unifiedSearch: UnifiedSearch_Mock!
    private var viewModel: UnifiedSearchViewModel!

    override func setUp() {
        super.setUp()
        unifiedSearch = .mock(client: chatClient)
        viewModel = makeViewModel()
    }

    override func tearDown() {
        viewModel?.searchTask?.cancel()
        viewModel?.sectionTasks.values.forEach { $0.cancel() }
        viewModel = nil
        unifiedSearch = nil
        super.tearDown()
    }

    // MARK: - Init

    func test_init_startsWithAnEmptyQuery() {
        XCTAssertEqual(viewModel.viewState, .emptyQuery)
        XCTAssertEqual(viewModel.searchText, "")
        XCTAssertTrue(viewModel.sections.isEmpty)
        XCTAssertEqual(unifiedSearch.searchCallCount, 0)
    }

    func test_init_withoutArguments_usesTheConfigOfUtils() {
        streamChat?.utils.unifiedSearchConfig = UnifiedSearchConfig(isUserSearchEnabled: true, previewItemsCount: 5)

        let viewModel = ViewModelsFactory.makeUnifiedSearchViewModel()

        XCTAssertTrue(viewModel.config.isUserSearchEnabled)
        XCTAssertEqual(viewModel.config.previewItemsCount, 5)
    }

    // MARK: - Searching

    func test_searchTextChange_showsLoadingUntilTheResultsArrive() async {
        let gate = Gate()
        unifiedSearch.searchHandler = { _ in
            await gate.wait()
            return .mock(messages: .mock(), channels: .mock(items: [.mock(cid: .unique, name: "Team Mateo")]))
        }

        viewModel.searchText = "Mateo"

        XCTAssertEqual(viewModel.viewState, .loading)
        await gate.open()
        await viewModel.searchTask?.value
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.query, "Mateo")
        XCTAssertEqual(viewModel.sections, [.channels])
        XCTAssertEqual(viewModel.channels?.items.map(\.name), ["Team Mateo"])
    }

    func test_searchTextChange_searchesOnEveryChange() async {
        viewModel.searchText = "M"
        await viewModel.searchTask?.value
        viewModel.searchText = "Ma"
        await viewModel.searchTask?.value

        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["M", "Ma"])
    }

    func test_searchTextChange_whenOnlyWhitespaceIsAdded_doesNotSearchAgain() async {
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        viewModel.searchText = "Mateo "
        await viewModel.searchTask?.value

        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["Mateo"])
    }

    func test_searchTextChange_whenEmptied_clearsTheResults() async {
        unifiedSearch.searchResult = .success(.mock(channels: .mock(items: [.mock(cid: .unique)])))
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        viewModel.searchText = ""

        XCTAssertEqual(viewModel.viewState, .emptyQuery)
        await viewModel.searchTask?.value
        XCTAssertEqual(unifiedSearch.clearResultsCallCount, 1)
        XCTAssertEqual(viewModel.viewState, .emptyQuery)
        XCTAssertTrue(viewModel.sections.isEmpty)
    }

    func test_search_whenUsersAreDisabled_doesNotRequestUsers() async {
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(unifiedSearch.searchQueries.first?.entities, [.channels, .messages])
        XCTAssertEqual(viewModel.requestedSections, [.channels, .messages])
    }

    func test_search_whenUsersAreEnabled_requestsUsers() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(isUserSearchEnabled: true))

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(unifiedSearch.searchQueries.first?.entities, [.users, .channels, .messages])
        XCTAssertEqual(viewModel.requestedSections, [.users, .channels, .messages])
    }

    func test_search_passesTheQueryOptionsOfTheConfig() async {
        viewModel = makeViewModel(
            config: UnifiedSearchConfig(matchesChannelMemberNames: true, includesMessageChannelMembers: true)
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(unifiedSearch.searchQueries.first?.matchesChannelMemberNames, true)
        XCTAssertEqual(unifiedSearch.searchQueries.first?.includesMessageChannelMembers, true)
    }

    func test_search_whenNoSectionHasResults_showsNoResults() async {
        unifiedSearch.searchResult = .success(.mock(messages: .mock(), channels: .mock()))

        viewModel.searchText = "Mateoo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.viewState, .noResults)
        XCTAssertEqual(viewModel.query, "Mateoo")
    }

    func test_search_whenTheRequestFails_showsTheFailure() async {
        unifiedSearch.searchResult = .failure(ClientError("Offline"))

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.viewState, .failed)
    }

    func test_search_whenAllRequestedSectionsFail_showsTheFailure() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                channels: .mock(error: .init(code: .backendUnavailable, message: "Unavailable"))
            )
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.viewState, .failed)
    }

    func test_search_whenNewSearchStarts_cancelsPreviousSearchAndSectionTasks() async {
        let searchCancelled = expectation(description: "Previous search task is cancelled")
        let sectionCancelled = expectation(description: "In-flight section task is cancelled")
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        unifiedSearch.loadMoreHandler = { _, _ in
            try await withTaskCancellationHandler {
                try await Task.sleep(nanoseconds: 60 * NSEC_PER_SEC)
                return UnifiedSearchResults.mock()
            } onCancel: {
                sectionCancelled.fulfill()
            }
        }
        viewModel.loadMore(.messages)

        unifiedSearch.searchHandler = { query in
            if query.text == "Mateo R" {
                try await withTaskCancellationHandler {
                    try await Task.sleep(nanoseconds: 60 * NSEC_PER_SEC)
                    return UnifiedSearchResults.mock()
                } onCancel: {
                    searchCancelled.fulfill()
                }
            }
            return .mock(channels: .mock(items: [.mock(cid: .unique)]))
        }
        viewModel.searchText = "Mateo R"
        try? await Task.sleep(nanoseconds: 20_000_000)
        viewModel.searchText = "Mateo Ruiz"

        await fulfillment(of: [sectionCancelled, searchCancelled], timeout: defaultTimeout)
        await viewModel.searchTask?.value
        XCTAssertEqual(viewModel.viewState, .results)
    }

    func test_retrySearch_repeatsTheSearch() async {
        unifiedSearch.searchResult = .failure(ClientError("Offline"))
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.searchResult = .success(.mock(channels: .mock(items: [.mock(cid: .unique)])))

        viewModel.retrySearch()

        XCTAssertEqual(viewModel.viewState, .loading)
        await viewModel.searchTask?.value
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["Mateo", "Mateo"])
    }

    func test_search_whenSuperseded_ignoresTheOutcomeOfTheOlderSearch() async {
        let supersededGate = Gate()
        let gate = Gate()
        unifiedSearch.searchHandler = { query in
            if query.text == "Ma" {
                await supersededGate.wait()
                throw ClientError("Superseded")
            }
            await gate.wait()
            return .mock(channels: .mock(items: [.mock(cid: .unique)]))
        }
        viewModel.searchText = "Ma"
        let supersededTask = viewModel.searchTask
        viewModel.searchText = "Mat"

        await supersededGate.open()
        await supersededTask?.value
        XCTAssertEqual(viewModel.viewState, .loading)

        await gate.open()
        await viewModel.searchTask?.value
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.query, "Mat")
    }

    func test_search_whenTheStateIsNotTheOneOfItsQuery_repeatsTheSearch() async {
        let unifiedSearch = unifiedSearch!
        let calls = Counter()
        unifiedSearch.searchHandler = { _ in
            if await calls.increment() == 1 {
                await unifiedSearch.setQuery(nil)
                return .mock()
            }
            return .mock(channels: .mock(items: [.mock(cid: .unique)]))
        }

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.viewState, .loading)
        await viewModel.searchTask?.value
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.query, "Mateo")
        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["Mateo", "Mateo"])
    }

    func test_search_whenTheStateIsNeverTheOneOfItsQuery_stopsRepeatingTheSearch() async {
        let unifiedSearch = unifiedSearch!
        unifiedSearch.searchHandler = { _ in
            await unifiedSearch.setQuery(nil)
            return .mock()
        }

        viewModel.searchText = "Mateo"
        for _ in 0..<5 {
            await viewModel.searchTask?.value
        }

        XCTAssertEqual(viewModel.viewState, .noResults)
        XCTAssertEqual(unifiedSearch.searchCallCount, 3)
    }

    // MARK: - Query Length

    func test_searchText_isCappedAtTheMaximumLength() async {
        let longText = String(repeating: "a", count: 100)

        viewModel.searchText = longText
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.searchText.count, 80)
        XCTAssertTrue(viewModel.isSearchTextAtLimit)
        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), [String(repeating: "a", count: 80)])
    }

    func test_searchText_isCappedCountingUnicodeScalars() {
        viewModel.searchText = String(repeating: "🇵🇹", count: 50)

        XCTAssertEqual(viewModel.searchText, String(repeating: "🇵🇹", count: 40))
        XCTAssertTrue(viewModel.isSearchTextAtLimit)
    }

    func test_isSearchTextAtLimit_whenBelowTheLimit_isFalse() {
        viewModel.searchText = String(repeating: "a", count: 79)

        XCTAssertFalse(viewModel.isSearchTextAtLimit)
    }

    func test_searchText_whenTheLimitFallsInsideACharacter_dropsTheWholeCharacter() {
        let text = String(repeating: "a", count: 78)

        viewModel.searchText = text + "👨‍👩‍👧‍👦"

        XCTAssertEqual(viewModel.searchText, text)
    }

    func test_isSearchTextAtLimit_whenInputWasRejectedBelowTheLimit_isTrueUntilTheTextChanges() {
        let text = String(repeating: "a", count: 78)
        viewModel.searchText = text

        viewModel.searchText = text + "👨‍👩‍👧‍👦"

        XCTAssertTrue(viewModel.isSearchTextAtLimit)

        viewModel.searchText = String(repeating: "a", count: 77)

        XCTAssertFalse(viewModel.isSearchTextAtLimit)
    }

    func test_searchText_whenVeryLong_isCapped() {
        viewModel.searchText = String(repeating: "Mateo 👨‍👩‍👧‍👦 ", count: 50000)

        XCTAssertLessThanOrEqual(viewModel.searchText.unicodeScalars.count, 80)
        XCTAssertTrue(viewModel.searchText.hasPrefix("Mateo 👨‍👩‍👧‍👦 Mateo"))
    }

    // MARK: - Sections

    func test_sections_areOrderedPeopleChannelsMessages_andHideTheEmptyOnes() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(isUserSearchEnabled: true))
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(items: [.mock(message: .mock(id: "m1"))]),
                users: .mock(items: [.mock(id: "u1")]),
                channels: .mock()
            )
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.sections, [.users, .messages])
    }

    func test_sections_whenASectionFailed_showsItWithItsError() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                channels: .mock(items: [.mock(cid: .unique)])
            )
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.sections, [.channels, .messages])
        XCTAssertEqual(viewModel.error(for: .messages)?.code, .backendTimeout)
        XCTAssertNil(viewModel.error(for: .channels))
    }

    func test_sections_whenASectionIsNotSupported_hidesIt() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .unsupported, message: "Search is disabled")),
                channels: .mock(items: [.mock(cid: .unique)])
            )
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.sections, [.channels])
    }

    func test_sections_whenTheOnlySectionWithContentIsNotSupported_showsNoResults() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .unsupported, message: "Search is disabled")), channels: .mock())
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.viewState, .noResults)
    }

    func test_errorMessage_whenPeopleAndChannelsLoaded_saysSoForMessages() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(isUserSearchEnabled: true))
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                users: .mock(items: [.mock(id: "u1")]),
                channels: .mock(items: [.mock(cid: .unique)])
            )
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(
            viewModel.errorMessage(for: .messages),
            "People and channels loaded. Messages can be retried on their own."
        )
        XCTAssertEqual(viewModel.errorTitle(for: .messages), "Couldn't load messages")
    }

    func test_errorMessage_whenPeopleAreNotSearched_isGeneric() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                channels: .mock(items: [.mock(cid: .unique)])
            )
        )

        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        XCTAssertEqual(viewModel.errorMessage(for: .messages), "This section can be retried on its own.")
    }

    // MARK: - Section Retry

    func test_retrySection_reloadsOnlyThatSection() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                channels: .mock(items: [.mock(cid: .unique, name: "Team Mateo")])
            )
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.reloadResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))])))

        viewModel.retry(.messages)

        XCTAssertEqual(viewModel.reloadingSections, [.messages])
        await viewModel.sectionTasks[.messages]?.value
        XCTAssertEqual(unifiedSearch.reloadEntities, [.messages])
        XCTAssertEqual(unifiedSearch.searchCallCount, 1)
        XCTAssertTrue(viewModel.reloadingSections.isEmpty)
        XCTAssertNil(viewModel.error(for: .messages))
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1"])
        XCTAssertEqual(viewModel.channels?.items.map(\.name), ["Team Mateo"])
    }

    func test_retrySection_whenItFailsAgain_keepsTheError() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                channels: .mock(items: [.mock(cid: .unique)])
            )
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.reloadResult = .failure(ClientError("Offline"))

        viewModel.retry(.messages)
        await viewModel.sectionTasks[.messages]?.value

        XCTAssertTrue(viewModel.reloadingSections.isEmpty)
        XCTAssertEqual(viewModel.error(for: .messages)?.code, .backendTimeout)
        XCTAssertEqual(viewModel.sections, [.channels, .messages])
    }

    func test_retrySection_whenItHasNoResults_hidesTheSection() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")), channels: .mock())
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        XCTAssertEqual(viewModel.viewState, .results)
        unifiedSearch.reloadResult = .success(.mock(messages: .mock()))

        viewModel.retry(.messages)
        await viewModel.sectionTasks[.messages]?.value

        XCTAssertEqual(viewModel.viewState, .noResults)
    }

    func test_retrySection_whileReloading_doesNotReloadAgain() async {
        let gate = Gate()
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.reloadHandler = { _ in
            await gate.wait()
            return .mock(messages: .mock())
        }

        viewModel.retry(.messages)
        viewModel.retry(.messages)
        await gate.open()
        await viewModel.sectionTasks[.messages]?.value

        XCTAssertEqual(unifiedSearch.reloadEntities, [.messages])
    }

    func test_retrySection_whenANewSearchStarted_ignoresItsOutcome() async {
        let gate = Gate()
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.reloadHandler = { _ in
            await gate.wait()
            return .mock(messages: .mock())
        }
        viewModel.retry(.messages)
        let reloadTask = viewModel.sectionTasks[.messages]
        unifiedSearch.searchHandler = { _ in
            try await Task.sleep(nanoseconds: 60 * NSEC_PER_SEC)
            return .mock()
        }

        viewModel.searchText = "Mateo Ruiz"
        await gate.open()
        await reloadTask?.value

        XCTAssertEqual(viewModel.viewState, .loading)
        XCTAssertTrue(viewModel.reloadingSections.isEmpty)
    }

    // MARK: - Pagination

    func test_loadMore_loadsTheNextPageOfTheSection() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.loadMoreResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))])))

        viewModel.loadMore(.messages)

        XCTAssertEqual(viewModel.loadingMoreSections, [.messages])
        await viewModel.sectionTasks[.messages]?.value
        XCTAssertEqual(unifiedSearch.loadMoreEntities, [.messages])
        XCTAssertEqual(unifiedSearch.loadMoreCalls.first?.limit, 30)
        XCTAssertEqual(unifiedSearch.searchCallCount, 1)
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1", "m2"])
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
        XCTAssertFalse(viewModel.hasMoreItems(in: .messages))
    }

    func test_loadMore_whenTheSectionHasNoMoreItems_doesNothing() async {
        unifiedSearch.searchResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))])))
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

        viewModel.loadMore(.messages)

        XCTAssertTrue(unifiedSearch.loadMoreCalls.isEmpty)
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
    }

    func test_loadMore_whenItFails_keepsTheLoadedRowsAndCanBeRetried() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.loadMoreResult = .failure(UnifiedSearchSectionError(code: .backendTimeout, message: "Timeout"))

        viewModel.loadMore(.messages)
        await viewModel.sectionTasks[.messages]?.value

        XCTAssertEqual(viewModel.failedLoadMoreSections, [.messages])
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1"])
        XCTAssertTrue(viewModel.hasMoreItems(in: .messages))
        XCTAssertEqual(viewModel.viewState, .results)

        unifiedSearch.loadMoreResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))])))
        viewModel.loadMore(.messages)
        XCTAssertTrue(viewModel.failedLoadMoreSections.isEmpty)
        await viewModel.sectionTasks[.messages]?.value

        XCTAssertEqual(unifiedSearch.loadMoreEntities, [.messages, .messages])
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1", "m2"])
        XCTAssertTrue(viewModel.failedLoadMoreSections.isEmpty)
    }

    func test_loadMore_whileLoadingMore_doesNotLoadAgain() async {
        let gate = Gate()
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.loadMoreHandler = { _, _ in
            await gate.wait()
            return .mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))]))
        }

        viewModel.loadMore(.messages)
        viewModel.loadMore(.messages)
        await gate.open()
        await viewModel.sectionTasks[.messages]?.value

        XCTAssertEqual(unifiedSearch.loadMoreEntities, [.messages])
    }

    func test_loadMore_clampsThePageSize() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(pageSize: 100))
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.loadMoreResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))])))

        viewModel.loadMore(.messages)
        await viewModel.sectionTasks[.messages]?.value

        XCTAssertEqual(unifiedSearch.loadMoreCalls.first?.limit, 30)
    }

    func test_loadMore_whenThePageAddsNoItems_loadsTheNextPage() async {
        let unifiedSearch = unifiedSearch!
        let calls = Counter()
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.loadMoreHandler = { _, _ in
            if await calls.increment() == 1 {
                return .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
            }
            return .mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))]))
        }

        viewModel.loadMore(.messages)
        for _ in 0..<2 {
            await viewModel.sectionTasks[.messages]?.value
        }

        XCTAssertEqual(unifiedSearch.loadMoreEntities, [.messages, .messages])
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1", "m2"])
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
    }

    func test_loadMore_whenPagesKeepAddingNoItems_stopsLoadingAndCanBeRequestedAgain() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value
        unifiedSearch.loadMoreResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )

        viewModel.loadMore(.messages)
        for _ in 0..<6 {
            await viewModel.sectionTasks[.messages]?.value
        }

        XCTAssertEqual(unifiedSearch.loadMoreCalls.count, 4)
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
        XCTAssertEqual(viewModel.failedLoadMoreSections, [.messages])
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1"])

        viewModel.loadMore(.messages)
        XCTAssertTrue(viewModel.failedLoadMoreSections.isEmpty)
        for _ in 0..<3 {
            await viewModel.sectionTasks[.messages]?.value
        }

        XCTAssertEqual(unifiedSearch.loadMoreCalls.count, 5)
        XCTAssertEqual(viewModel.failedLoadMoreSections, [.messages])
    }

    // MARK: - Selection

    func test_channelSelectionInfo_forAChannel_opensTheChannel() {
        let channel = ChatChannel.mock(cid: .unique, name: "Team Mateo")

        let info = viewModel.channelSelectionInfo(for: channel)

        XCTAssertEqual(info.channel.cid, channel.cid)
        XCTAssertNil(info.message)
        XCTAssertEqual(info.searchType, .channels)
    }

    func test_channelSelectionInfo_forAMessage_opensItsChannelAtTheMessage() async {
        let channel = ChatChannel.mock(cid: .unique, name: "Team Mateo")
        let message = ChatMessage.mock(id: "m1", cid: channel.cid, text: "Mateo is here")

        let info = await viewModel.channelSelectionInfo(for: .mock(message: message, channel: channel))

        XCTAssertEqual(info?.channel.cid, channel.cid)
        XCTAssertEqual(info?.message?.id, "m1")
        XCTAssertEqual(info?.searchType, .messages)
        XCTAssertEqual(info?.id, "\(channel.cid.id)-m1")
    }

    func test_directMessageChannelController_isForTheCurrentUserAndTheSelectedUser() {
        let controller = viewModel.directMessageChannelController(for: .mock(id: "mateo"))

        XCTAssertNotNil(controller)
        XCTAssertNil(controller?.cid)
    }

    func test_directMessageChannelController_whenSelectedUserIsCurrentUser_returnsNil() {
        let currentUserId = chatClient.currentUserId!

        let controller = viewModel.directMessageChannelController(for: .mock(id: currentUserId))

        XCTAssertNil(controller)
    }

    func test_canSelectUser_whenUserIsCurrentUser_returnsFalse() {
        let currentUserId = chatClient.currentUserId!

        XCTAssertFalse(viewModel.canSelect(.mock(id: currentUserId)))
        XCTAssertTrue(viewModel.canSelect(.mock(id: .unique)))
    }

    // MARK: - Texts

    func test_errorTitles() {
        XCTAssertEqual(viewModel.errorTitle(for: .users), "Couldn't load people")
        XCTAssertEqual(viewModel.errorTitle(for: .channels), "Couldn't load channels")
        XCTAssertEqual(viewModel.errorTitle(for: .messages), "Couldn't load messages")
    }

    func test_titles() {
        XCTAssertEqual(viewModel.title(for: .users), "People")
        XCTAssertEqual(viewModel.title(for: .channels), "Channels")
        XCTAssertEqual(viewModel.title(for: .messages), "Messages")
    }

    // MARK: - Helpers

    private func makeViewModel(config: UnifiedSearchConfig? = nil) -> UnifiedSearchViewModel {
        UnifiedSearchViewModel(unifiedSearch: unifiedSearch, config: config ?? UnifiedSearchConfig())
    }
}

private actor Counter {
    private var count = 0

    func increment() -> Int {
        count += 1
        return count
    }
}

private actor Gate {
    private var isOpen = false
    private var waiters = [CheckedContinuation<Void, Never>]()

    func wait() async {
        guard !isOpen else { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    func open() {
        isOpen = true
        waiters.forEach { $0.resume() }
        waiters.removeAll()
    }
}
