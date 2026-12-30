//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor final class UnifiedSearchViewModel_Tests: StreamChatTestCase {
    private var controller: ChatUnifiedSearchController_Mock!
    private var unifiedSearch: UnifiedSearch_Mock!
    private var viewModel: UnifiedSearchViewModel!
    // Requests which must stay in flight until the end of the test wait for it.
    private let pendingGate = Gate()

    override func setUp() {
        super.setUp()
        controller = .mock(client: chatClient)
        unifiedSearch = controller.unifiedSearch
        viewModel = makeViewModel()
    }

    override func tearDown() {
        let pendingGate = pendingGate
        Task { await pendingGate.open() }
        viewModel = nil
        unifiedSearch = nil
        controller = nil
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
        streamChat?.utils.unifiedSearchConfig = UnifiedSearchConfig(pageSize: 5)

        let viewModel = ViewModelsFactory.makeUnifiedSearchViewModel()

        XCTAssertEqual(viewModel.config.pageSize, 5)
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
        await waitForSearch()
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.query, "Mateo")
        XCTAssertEqual(viewModel.sections, [.channels])
        XCTAssertEqual(viewModel.channels?.items.map(\.name), ["Team Mateo"])
    }

    func test_searchTextChange_searchesOnEveryChange() async {
        viewModel.searchText = "M"
        await waitForSearch()
        viewModel.searchText = "Ma"
        await waitForSearch()

        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["M", "Ma"])
    }

    func test_searchTextChange_whenOnlyWhitespaceIsAdded_doesNotSearchAgain() async {
        viewModel.searchText = "Mateo"
        await waitForSearch()
        viewModel.searchText = "Mateo "

        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["Mateo"])
    }

    func test_searchTextChange_whenEmptied_clearsTheResults() async {
        unifiedSearch.searchResult = .success(.mock(channels: .mock(items: [.mock(cid: .unique)])))
        viewModel.searchText = "Mateo"
        await waitForSearch()

        viewModel.searchText = ""

        XCTAssertEqual(viewModel.viewState, .emptyQuery)
        XCTAssertNil(controller.query)
        XCTAssertTrue(viewModel.sections.isEmpty)
    }

    func test_search_whenUsersAreDisabled_doesNotRequestUsers() async {
        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(unifiedSearch.searchQueries.first?.entities, [.channels, .messages])
        XCTAssertEqual(viewModel.requestedSections, [.channels, .messages])
    }

    func test_search_whenUsersAreEnabled_requestsUsers() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(sections: [.users, .channels, .messages]))

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(unifiedSearch.searchQueries.first?.entities, [.users, .channels, .messages])
        XCTAssertEqual(viewModel.requestedSections, [.users, .channels, .messages])
    }

    func test_sections_followTheOrderOfTheConfig() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(sections: [.messages, .users, .channels]))
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(items: [.mock(message: .mock(id: "m1"))]),
                users: .mock(items: [.mock(id: "u1")]),
                channels: .mock(items: [.mock(cid: .unique)])
            )
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.requestedSections, [.messages, .users, .channels])
        XCTAssertEqual(viewModel.sections, [.messages, .users, .channels])
    }

    func test_search_whenASectionIsLeftOut_doesNotRequestIt() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(sections: [.users, .messages]))

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(unifiedSearch.searchQueries.first?.entities, [.users, .messages])
        XCTAssertEqual(viewModel.requestedSections, [.users, .messages])
    }

    func test_requestedSections_ignoreUnsupportedAndRepeatedSections() {
        viewModel = makeViewModel(
            config: UnifiedSearchConfig(sections: [.messages, "threads", .channels, .messages])
        )

        XCTAssertEqual(viewModel.requestedSections, [.messages, .channels])
    }

    func test_requestedSections_whenNoSectionIsSupported_areTheDefaultSections() {
        viewModel = makeViewModel(config: UnifiedSearchConfig(sections: ["threads"]))

        XCTAssertEqual(viewModel.requestedSections, [.channels, .messages])
    }

    func test_search_passesTheQueryOptionsOfTheConfig() async {
        viewModel = makeViewModel(
            config: UnifiedSearchConfig(matchesChannelMemberNames: true, includesMessageChannelMembers: true)
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(unifiedSearch.searchQueries.first?.matchesChannelMemberNames, true)
        XCTAssertEqual(unifiedSearch.searchQueries.first?.includesMessageChannelMembers, true)
    }

    func test_screenState_followsTheBuiltInSections() async {
        XCTAssertTrue(viewModel.isEmptyQuery)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isFailed)
        XCTAssertFalse(viewModel.isEmpty)

        let gate = Gate()
        unifiedSearch.searchHandler = { _ in
            await gate.wait()
            return .mock(channels: .mock(items: [.mock(cid: .unique)]))
        }
        viewModel.searchText = "Mateo"
        XCTAssertTrue(viewModel.isLoading)
        XCTAssertFalse(viewModel.isEmptyQuery)

        await gate.open()
        await waitForSearch()
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertFalse(viewModel.isFailed)
    }

    func test_screenState_whenNoSectionHasResults_isEmpty() async {
        unifiedSearch.searchResult = .success(.mock(messages: .mock(), channels: .mock()))

        viewModel.searchText = "Mateoo"
        await waitForSearch()

        XCTAssertTrue(viewModel.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isFailed)
    }

    func test_screenState_whenTheRequestFails_isFailed() async {
        unifiedSearch.searchResult = .failure(ClientError("Offline"))

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertTrue(viewModel.isFailed)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isEmpty)
    }

    func test_screenState_whenHasResults_showsTheList() async {
        let viewModel = CustomSectionsUnifiedSearchViewModel(controller: controller, config: UnifiedSearchConfig())
        viewModel.showsCustomSectionResults = true
        self.viewModel = viewModel
        let gate = Gate()
        unifiedSearch.searchHandler = { _ in
            await gate.wait()
            return .mock(messages: .mock(), channels: .mock())
        }

        viewModel.searchText = "Mateo"

        XCTAssertEqual(viewModel.viewState, .loading)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isEmpty)

        await gate.open()
        await waitForSearch()
        XCTAssertEqual(viewModel.viewState, .noResults)
        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isFailed)
    }

    func test_screenState_whenHasResultsAndTheRequestFails_showsTheList() async {
        let viewModel = CustomSectionsUnifiedSearchViewModel(controller: controller, config: UnifiedSearchConfig())
        viewModel.showsCustomSectionResults = true
        self.viewModel = viewModel
        unifiedSearch.searchResult = .failure(ClientError("Offline"))

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.viewState, .failed)
        XCTAssertFalse(viewModel.isFailed)
        XCTAssertFalse(viewModel.isLoading)
    }

    func test_screenState_whenLoadingResults_keepsTheLoadingScreenAfterAnEmptyResult() async {
        let viewModel = CustomSectionsUnifiedSearchViewModel(controller: controller, config: UnifiedSearchConfig())
        viewModel.loadingCustomSections = true
        self.viewModel = viewModel
        unifiedSearch.searchResult = .success(.mock(messages: .mock(), channels: .mock()))

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.viewState, .noResults)
        XCTAssertTrue(viewModel.isLoading)
        XCTAssertFalse(viewModel.isEmpty)
    }

    func test_screenState_whenLoadingResults_keepsTheLoadingScreenAfterAFailure() async {
        let viewModel = CustomSectionsUnifiedSearchViewModel(controller: controller, config: UnifiedSearchConfig())
        viewModel.loadingCustomSections = true
        self.viewModel = viewModel
        unifiedSearch.searchResult = .failure(ClientError("Offline"))

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.viewState, .failed)
        XCTAssertTrue(viewModel.isLoading)
        XCTAssertFalse(viewModel.isFailed)
    }

    func test_screenState_whenTheBuiltInSectionsHaveResults_showsTheListWhileLoadingResults() async {
        let viewModel = CustomSectionsUnifiedSearchViewModel(controller: controller, config: UnifiedSearchConfig())
        viewModel.loadingCustomSections = true
        self.viewModel = viewModel
        unifiedSearch.searchResult = .success(.mock(channels: .mock(items: [.mock(cid: .unique)])))

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertEqual(viewModel.viewState, .results)
    }

    func test_viewState_hasADistinctNameForEachState() {
        let states: [UnifiedSearchViewState] = [.emptyQuery, .loading, .results, .noResults, .failed]

        XCTAssertEqual(Set(states).count, states.count)
        XCTAssertEqual(states.map(\.description), ["emptyQuery", "loading", "results", "noResults", "failed"])
    }

    func test_screenState_whenTheQueryIsEmpty_ignoresTheCustomSections() {
        viewModel.hasCustomSectionResults = true
        viewModel.isLoadingCustomSections = true

        XCTAssertTrue(viewModel.isEmptyQuery)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertFalse(viewModel.isFailed)
    }

    func test_screenState_whenTheCustomSectionsChange_isPublished() async {
        unifiedSearch.searchResult = .success(.mock(messages: .mock(), channels: .mock()))
        viewModel.searchText = "Mateo"
        await waitForSearch()
        XCTAssertTrue(viewModel.isEmpty)
        var published = [Bool]()
        let cancellable = viewModel.$isEmpty.dropFirst().sink { published.append($0) }

        viewModel.hasCustomSectionResults = true

        XCTAssertEqual(published, [false])
        XCTAssertFalse(viewModel.isEmpty)
        cancellable.cancel()
    }

    func test_search_resetsTheCustomSections() async {
        viewModel.hasCustomSectionResults = true
        viewModel.isLoadingCustomSections = true
        unifiedSearch.searchResult = .success(.mock(messages: .mock(), channels: .mock()))

        viewModel.searchText = "Mateo"

        XCTAssertFalse(viewModel.hasCustomSectionResults)
        XCTAssertFalse(viewModel.isLoadingCustomSections)
        XCTAssertTrue(viewModel.isLoading)
        await waitForSearch()
        XCTAssertTrue(viewModel.isEmpty)
    }

    func test_search_whenNoSectionHasResults_showsNoResults() async {
        unifiedSearch.searchResult = .success(.mock(messages: .mock(), channels: .mock()))

        viewModel.searchText = "Mateoo"
        await waitForSearch()

        XCTAssertEqual(viewModel.viewState, .noResults)
        XCTAssertEqual(viewModel.query, "Mateoo")
    }

    func test_search_whenTheRequestFails_showsTheFailure() async {
        unifiedSearch.searchResult = .failure(ClientError("Offline"))

        viewModel.searchText = "Mateo"
        await waitForSearch()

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
        await waitForSearch()

        XCTAssertEqual(viewModel.viewState, .failed)
    }

    func test_search_whenNewSearchStarts_stopsShowingTheSectionsLoadingMore() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        let pendingGate = pendingGate
        unifiedSearch.loadMoreHandler = { _, _ in
            await pendingGate.wait()
            return .mock()
        }
        viewModel.loadMore(.messages)
        XCTAssertEqual(viewModel.loadingMoreSections, [.messages])

        viewModel.searchText = "Mateo Ruiz"

        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
        await waitForSearch()
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
        XCTAssertTrue(viewModel.failedLoadMoreSections.isEmpty)
    }

    func test_retrySearch_repeatsTheSearch() async {
        unifiedSearch.searchResult = .failure(ClientError("Offline"))
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.searchResult = .success(.mock(channels: .mock(items: [.mock(cid: .unique)])))

        viewModel.retrySearch()

        XCTAssertEqual(viewModel.viewState, .loading)
        await waitForSearch()
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["Mateo", "Mateo"])
    }

    func test_search_whenSuperseded_ignoresTheOutcomeOfTheOlderSearch() async {
        let started = expectation(description: "Latest request started")
        let gate = Gate()
        unifiedSearch.searchHandler = { query in
            guard query.text == "Mat" else { throw ClientError("Superseded") }
            started.fulfill()
            await gate.wait()
            return .mock(channels: .mock(items: [.mock(cid: .unique)]))
        }
        viewModel.searchText = "Ma"
        viewModel.searchText = "Mat"

        await fulfillment(of: [started], timeout: defaultTimeout)
        XCTAssertEqual(viewModel.viewState, .loading)

        await gate.open()
        await waitForSearch()
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.query, "Mat")
    }

    func test_search_afterRapidClear_requestsTheLatestTextOnlyOnce() async {
        unifiedSearch.searchResult = .success(.mock(channels: .mock(items: [.mock(cid: .unique)])))
        viewModel.searchText = "Ma"
        viewModel.searchText = ""
        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.query, "Mateo")
        XCTAssertEqual(controller.query?.text, "Mateo")
        XCTAssertEqual(unifiedSearch.searchQueries.map(\.text), ["Mateo"])
    }

    // MARK: - Query Length

    func test_searchText_isCappedAtTheMaximumLength() async {
        let longText = String(repeating: "a", count: 100)

        viewModel.searchText = longText
        await waitForSearch()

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
        viewModel = makeViewModel(config: UnifiedSearchConfig(sections: [.users, .channels, .messages]))
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(items: [.mock(message: .mock(id: "m1"))]),
                users: .mock(items: [.mock(id: "u1")]),
                channels: .mock()
            )
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.sections, [.users, .messages])
    }

    func test_showsSeeAll_whenASectionHasNoMoreResultsThanItPreviews_isFalse() async {
        unifiedSearch.searchResult = .success(
            .mock(channels: .mock(items: [.mock(cid: .unique), .mock(cid: .unique), .mock(cid: .unique)]))
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertFalse(viewModel.showsSeeAll(for: .channels))
    }

    func test_showsSeeAll_whenASectionHasMoreResultsThanItPreviews_isTrue() async {
        unifiedSearch.searchResult = .success(
            .mock(channels: .mock(items: (0..<4).map { _ in .mock(cid: .unique) }))
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertTrue(viewModel.showsSeeAll(for: .channels))
    }

    func test_showsSeeAll_followsTheConfiguredPreviewItemsCount() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(previewItemsCount: 5))
        unifiedSearch.searchResult = .success(
            .mock(channels: .mock(items: (0..<5).map { _ in .mock(cid: .unique) }))
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertFalse(viewModel.showsSeeAll(for: .channels))
    }

    func test_showsSeeAll_whenASectionHasMoreResultsToLoad_isTrue() async {
        unifiedSearch.searchResult = .success(
            .mock(channels: .mock(items: [.mock(cid: .unique)], hasMoreItems: true))
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertTrue(viewModel.showsSeeAll(for: .channels))
    }

    func test_showsSeeAll_whenASectionFailed_isFalse() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(items: [.mock(message: .mock(id: "m1"))]),
                channels: .mock(error: .init(code: .backendTimeout, message: "Timeout"))
            )
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertFalse(viewModel.showsSeeAll(for: .channels))
    }

    func test_sections_whenASectionFailed_showsItWithItsError() async {
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")),
                channels: .mock(items: [.mock(cid: .unique)])
            )
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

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
        await waitForSearch()

        XCTAssertEqual(viewModel.sections, [.channels])
    }

    func test_sections_whenTheOnlySectionWithContentIsNotSupported_showsNoResults() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .unsupported, message: "Search is disabled")), channels: .mock())
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.viewState, .noResults)
    }

    func test_errorMessage_isTheSameForEverySection() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(sections: [.users, .channels, .messages]))
        let error = UnifiedSearchSectionError(code: .backendTimeout, message: "Timeout")
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: error),
                users: .mock(items: [.mock(id: "u1")]),
                channels: .mock(error: error)
            )
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.errorMessage(for: .messages, error: error), "Your other results are still available.")
        XCTAssertEqual(viewModel.errorMessage(for: .channels, error: error), "Your other results are still available.")
        XCTAssertEqual(viewModel.errorTitle(for: .messages, error: error), "Couldn't load messages")
        XCTAssertEqual(viewModel.errorTitle(for: .channels, error: error), "Couldn't load channels")
    }

    func test_sectionErrors_areTheErrorsOfTheFailedSections() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(sections: [.users, .channels, .messages]))
        let timeout = UnifiedSearchSectionError(code: .backendTimeout, message: "Timeout")
        let internalError = UnifiedSearchSectionError(code: .internalError, message: "Internal")
        unifiedSearch.searchResult = .success(
            .mock(
                messages: .mock(error: internalError),
                users: .mock(items: [.mock(id: "u1")]),
                channels: .mock(error: timeout)
            )
        )

        viewModel.searchText = "Mateo"
        await waitForSearch()

        XCTAssertEqual(viewModel.sectionErrors, [.channels: timeout, .messages: internalError])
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
        await waitForSearch()
        unifiedSearch.reloadResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))])))

        viewModel.retry(.messages)

        XCTAssertEqual(viewModel.reloadingSections, [.messages])
        await waitForReload(.messages)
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
        await waitForSearch()
        unifiedSearch.reloadResult = .failure(ClientError("Offline"))

        viewModel.retry(.messages)
        await waitForReload(.messages)

        XCTAssertTrue(viewModel.reloadingSections.isEmpty)
        XCTAssertEqual(viewModel.error(for: .messages)?.code, .backendTimeout)
        XCTAssertEqual(viewModel.sections, [.channels, .messages])
    }

    func test_retrySection_whenItHasNoResults_hidesTheSection() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")), channels: .mock())
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        XCTAssertEqual(viewModel.viewState, .results)
        unifiedSearch.reloadResult = .success(.mock(messages: .mock()))

        viewModel.retry(.messages)
        await waitForReload(.messages)

        XCTAssertEqual(viewModel.viewState, .noResults)
    }

    func test_retrySection_whileReloading_doesNotReloadAgain() async {
        let gate = Gate()
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.reloadHandler = { _ in
            await gate.wait()
            return .mock(messages: .mock())
        }

        viewModel.retry(.messages)
        viewModel.retry(.messages)
        await gate.open()
        await waitForReload(.messages)

        XCTAssertEqual(unifiedSearch.reloadEntities, [.messages])
    }

    func test_retrySection_whenANewSearchStarted_ignoresItsOutcome() async {
        let gate = Gate()
        let started = expectation(description: "Reload started")
        let completed = expectation(description: "Reload released")
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(error: .init(code: .backendTimeout, message: "Timeout")))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.reloadHandler = { _ in
            started.fulfill()
            await gate.wait()
            completed.fulfill()
            return .mock(messages: .mock())
        }
        viewModel.retry(.messages)
        await fulfillment(of: [started], timeout: defaultTimeout)
        let pendingGate = pendingGate
        unifiedSearch.searchHandler = { _ in
            await pendingGate.wait()
            return .mock()
        }

        viewModel.searchText = "Mateo Ruiz"
        await gate.open()
        await fulfillment(of: [completed], timeout: defaultTimeout)

        XCTAssertEqual(viewModel.viewState, .loading)
        XCTAssertTrue(viewModel.reloadingSections.isEmpty)
    }

    // MARK: - Pagination

    func test_loadMore_loadsTheNextPageOfTheSection() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.loadMoreResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))])))

        viewModel.loadMore(.messages)

        XCTAssertEqual(viewModel.loadingMoreSections, [.messages])
        await waitForLoadMore(.messages)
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
        await waitForSearch()

        viewModel.loadMore(.messages)

        XCTAssertTrue(unifiedSearch.loadMoreCalls.isEmpty)
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
    }

    func test_loadMore_whenItFails_keepsTheLoadedRowsAndCanBeRetried() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.loadMoreResult = .failure(UnifiedSearchSectionError(code: .backendTimeout, message: "Timeout"))

        viewModel.loadMore(.messages)
        await waitForLoadMore(.messages)

        XCTAssertEqual(viewModel.failedLoadMoreSections, [.messages])
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1"])
        XCTAssertTrue(viewModel.hasMoreItems(in: .messages))
        XCTAssertEqual(viewModel.viewState, .results)
        XCTAssertEqual(viewModel.snackBarText, "Error loading more")

        unifiedSearch.loadMoreResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))])))
        viewModel.loadMore(.messages)
        XCTAssertTrue(viewModel.failedLoadMoreSections.isEmpty)
        await waitForLoadMore(.messages)

        XCTAssertEqual(unifiedSearch.loadMoreEntities, [.messages, .messages])
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1", "m2"])
        XCTAssertTrue(viewModel.failedLoadMoreSections.isEmpty)
    }

    func test_loadMoreErrorText_isTheSameForEverySection() {
        XCTAssertEqual(viewModel.loadMoreErrorText(for: .users), "Error loading more")
        XCTAssertEqual(viewModel.loadMoreErrorText(for: .channels), "Error loading more")
        XCTAssertEqual(viewModel.loadMoreErrorText(for: .messages), "Error loading more")
    }

    func test_loadMore_whileLoadingMore_doesNotLoadAgain() async {
        let gate = Gate()
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.loadMoreHandler = { _, _ in
            await gate.wait()
            return .mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))]))
        }

        viewModel.loadMore(.messages)
        viewModel.loadMore(.messages)
        await gate.open()
        await waitForLoadMore(.messages)

        XCTAssertEqual(unifiedSearch.loadMoreEntities, [.messages])
    }

    func test_loadMore_clampsThePageSize() async {
        viewModel = makeViewModel(config: UnifiedSearchConfig(pageSize: 100))
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.loadMoreResult = .success(.mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))])))

        viewModel.loadMore(.messages)
        await waitForLoadMore(.messages)

        XCTAssertEqual(unifiedSearch.loadMoreCalls.first?.limit, 30)
    }

    func test_loadMore_whenThePageAddsNoItems_loadsTheNextPage() async {
        let unifiedSearch = unifiedSearch!
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.loadMoreHandler = { _, _ in
            if unifiedSearch.loadMoreCalls.count == 1 {
                return .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
            }
            return .mock(messages: .mock(items: [.mock(message: .mock(id: "m2"))]))
        }

        viewModel.loadMore(.messages)
        await waitUntil(viewModel.$messages) { $0?.items.map(\.id) == ["m1", "m2"] }

        XCTAssertEqual(unifiedSearch.loadMoreEntities, [.messages, .messages])
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1", "m2"])
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
    }

    func test_loadMore_whenPagesKeepAddingNoItems_stopsLoadingAndCanBeRequestedAgain() async {
        unifiedSearch.searchResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )
        viewModel.searchText = "Mateo"
        await waitForSearch()
        unifiedSearch.loadMoreResult = .success(
            .mock(messages: .mock(items: [.mock(message: .mock(id: "m1"))], hasMoreItems: true))
        )

        viewModel.loadMore(.messages)
        await waitUntil(viewModel.$failedLoadMoreSections) { $0.contains(.messages) }

        XCTAssertEqual(unifiedSearch.loadMoreCalls.count, 4)
        XCTAssertTrue(viewModel.loadingMoreSections.isEmpty)
        XCTAssertEqual(viewModel.failedLoadMoreSections, [.messages])
        XCTAssertNil(viewModel.snackBarText)
        XCTAssertEqual(viewModel.messages?.items.map(\.id), ["m1"])

        viewModel.loadMore(.messages)
        XCTAssertTrue(viewModel.failedLoadMoreSections.isEmpty)
        await waitUntil(viewModel.$failedLoadMoreSections) { $0.contains(.messages) }

        XCTAssertEqual(unifiedSearch.loadMoreCalls.count, 5)
        XCTAssertEqual(viewModel.failedLoadMoreSections, [.messages])
    }

    // MARK: - Selection

    func test_isConnected_isFalseUntilTheClientIsConnected() {
        XCTAssertFalse(viewModel.isConnected)

        chatClient.connectionStatus_mock = .connecting
        XCTAssertFalse(viewModel.isConnected)

        chatClient.connectionStatus_mock = .connected
        XCTAssertTrue(viewModel.isConnected)
    }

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

    func test_channelSelectionInfo_forThreadReply_whenOpensThreadRepliesDirectly_loadsChannelAndParent() async {
        let api = chatClient.mockAPIClient
        defer { api.cleanUp() }
        let cid = ChannelId.unique
        let parentId = MessageId.unique
        let channel = ChatChannel.mock(cid: cid, name: "Team Mateo")
        let reply = ChatMessage.mock(id: .unique, cid: cid, text: "Thread reply", parentMessageId: parentId)

        let channelRequested = expectation(description: "Channel sync requested")
        api.request_expectation = channelRequested
        let task = Task {
            await viewModel.channelSelectionInfo(for: .mock(message: reply, channel: channel))
        }
        await fulfillment(of: [channelRequested], timeout: defaultTimeout)

        let parentRequested = expectation(description: "Parent message requested")
        api.request_expectation = parentRequested
        api.test_simulateResponse(.success(ChannelPayload.dummy(channel: .dummy(cid: cid))))
        await fulfillment(of: [parentRequested], timeout: defaultTimeout)

        api.test_simulateResponse(.success(GetMessageResponse.dummy(message: .dummy(messageId: parentId, cid: cid))))
        let info = await task.value

        XCTAssertEqual(info?.channel.cid, cid)
        XCTAssertEqual(info?.message?.id, reply.id)
        XCTAssertEqual(info?.threadReplyNavigation, .threadDirectly)
        XCTAssertEqual(chatClient.channelController(for: cid).dataStore.message(id: parentId)?.id, parentId)
    }

    func test_channelSelectionInfo_forThreadReply_whenParentFetchFails_returnsNil() async {
        let api = chatClient.mockAPIClient
        defer { api.cleanUp() }
        let cid = ChannelId.unique
        let parentId = MessageId.unique
        let channel = ChatChannel.mock(cid: cid, name: "Team Mateo")
        let reply = ChatMessage.mock(id: .unique, cid: cid, text: "Thread reply", parentMessageId: parentId)

        let channelRequested = expectation(description: "Channel sync requested")
        api.request_expectation = channelRequested
        let task = Task {
            await viewModel.channelSelectionInfo(for: .mock(message: reply, channel: channel))
        }
        await fulfillment(of: [channelRequested], timeout: defaultTimeout)

        let parentRequested = expectation(description: "Parent message requested")
        api.request_expectation = parentRequested
        api.test_simulateResponse(.success(ChannelPayload.dummy(channel: .dummy(cid: cid))))
        await fulfillment(of: [parentRequested], timeout: defaultTimeout)

        api.test_simulateResponse(Result<GetMessageResponse, Error>.failure(URLError(.badServerResponse)))
        let info = await task.value

        XCTAssertNil(info)
    }

    func test_channelSelectionInfo_forThreadReply_whenOpensThreadRepliesDirectlyIsFalse_skipsPreloading() async {
        let api = chatClient.mockAPIClient
        defer { api.cleanUp() }
        viewModel = makeViewModel(config: UnifiedSearchConfig(opensThreadRepliesDirectly: false))
        let channel = ChatChannel.mock(cid: .unique, name: "Team Mateo")
        let reply = ChatMessage.mock(id: "r1", cid: channel.cid, text: "Thread reply", parentMessageId: .unique)

        let info = await viewModel.channelSelectionInfo(for: .mock(message: reply, channel: channel))

        XCTAssertEqual(info?.channel.cid, channel.cid)
        XCTAssertEqual(info?.message?.id, "r1")
        XCTAssertEqual(info?.threadReplyNavigation, .channelThenThread)
        XCTAssertNil(api.request_endpoint)
    }

    func test_directMessageChannelController_isForTheCurrentUserAndTheSelectedUser() {
        let controller = viewModel.directMessageChannelController(for: .mock(id: "mateo"))

        XCTAssertNotNil(controller)
        XCTAssertNil(controller?.cid)
        XCTAssertEqual(controller?.createsChannelOnFirstMessage, true)
        XCTAssertEqual(controller?.isChannelCreated, false)
    }

    func test_directMessageChannelController_whenDeferredCreationDisabled_createsImmediately() {
        viewModel.createsDirectMessageChannelOnFirstMessage = false

        let controller = viewModel.directMessageChannelController(for: .mock(id: "mateo"))

        XCTAssertNotNil(controller)
        XCTAssertNil(controller?.cid)
        XCTAssertEqual(controller?.createsChannelOnFirstMessage, false)
    }

    func test_immediateUserDestination_whenDeferredCreationEnabled_returnsDestinationWithoutSynchronizing() {
        let user = ChatUser.mock(id: .unique)

        let destination = viewModel.immediateUserDestination(for: user)

        XCTAssertEqual(destination?.user.id, user.id)
        XCTAssertEqual(destination?.channelController?.createsChannelOnFirstMessage, true)
        XCTAssertEqual(destination?.channelController?.isChannelCreated, false)
    }

    func test_immediateUserDestination_whenDeferredCreationDisabledAndNotStored_returnsNil() {
        viewModel.createsDirectMessageChannelOnFirstMessage = false

        let destination = viewModel.immediateUserDestination(for: .mock(id: .unique))

        XCTAssertNil(destination)
    }

    func test_loadUserDestination_whenDeferredController_returnsWithoutSynchronizing() async {
        let user = ChatUser.mock(id: .unique)
        let channelController = SynchronizingChannelController_Mock.make(client: chatClient)
        channelController.createsChannelOnFirstMessage = true
        let viewModel = UserChannelUnifiedSearchViewModel(controller: controller, userChannelController: channelController)

        let destination = await viewModel.loadUserDestination(for: user)

        XCTAssertEqual(channelController.synchronize_callCount, 0)
        XCTAssertEqual(destination?.user.id, user.id)
        XCTAssertTrue(destination?.channelController === channelController)
    }

    func test_directMessageChannelController_whenSelectedUserIsCurrentUser_returnsNil() {
        let currentUserId = chatClient.currentUserId!

        let controller = viewModel.directMessageChannelController(for: .mock(id: currentUserId))

        XCTAssertNil(controller)
    }

    func test_loadUserDestination_whenTheChannelLoads_returnsTheDestination() async {
        let user = ChatUser.mock(id: .unique)
        let channel = ChatChannel.mock(cid: ChannelId(type: .messaging, id: "!members-\(String.unique)"))
        let channelController = SynchronizingChannelController_Mock.make(client: chatClient)
        channelController.loadedChannel = channel
        let viewModel = UserChannelUnifiedSearchViewModel(controller: controller, userChannelController: channelController)

        let destination = await viewModel.loadUserDestination(for: user)

        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertEqual(destination?.user.id, user.id)
        XCTAssertTrue(destination?.channelController === channelController)
    }

    func test_loadUserDestination_whenTheChannelFailsToLoad_returnsNil() async {
        let channelController = SynchronizingChannelController_Mock.make(client: chatClient)
        channelController.synchronizeError = TestError()
        let viewModel = UserChannelUnifiedSearchViewModel(controller: controller, userChannelController: channelController)

        let destination = await viewModel.loadUserDestination(for: .mock(id: .unique))

        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertNil(destination)
    }

    func test_loadUserDestination_whenTheUserIsTheCurrentUser_returnsNil() async {
        let destination = await viewModel.loadUserDestination(for: .mock(id: chatClient.currentUserId!))

        XCTAssertNil(destination)
    }

    func test_canSelectUser_whenUserIsCurrentUser_returnsFalse() {
        let currentUserId = chatClient.currentUserId!

        XCTAssertFalse(viewModel.canSelect(.mock(id: currentUserId)))
        XCTAssertTrue(viewModel.canSelect(.mock(id: .unique)))
    }

    // MARK: - Texts

    func test_errorTitles() {
        let error = UnifiedSearchSectionError(code: .internalError, message: "Internal")
        XCTAssertEqual(viewModel.errorTitle(for: .users, error: error), "Couldn't load people")
        XCTAssertEqual(viewModel.errorTitle(for: .channels, error: error), "Couldn't load channels")
        XCTAssertEqual(viewModel.errorTitle(for: .messages, error: error), "Couldn't load messages")
    }

    func test_handle_isTheUserIdWithAnAtSign() {
        XCTAssertEqual(viewModel.handle(for: .mock(id: "leia", name: "Leia Organa")), "@leia")
    }

    func test_titles() {
        XCTAssertEqual(viewModel.title(for: .users), "People")
        XCTAssertEqual(viewModel.title(for: .channels), "Channels")
        XCTAssertEqual(viewModel.title(for: .messages), "Messages")
    }

    // MARK: - Helpers

    private func makeViewModel(config: UnifiedSearchConfig? = nil) -> UnifiedSearchViewModel {
        UnifiedSearchViewModel(controller: controller, config: config ?? UnifiedSearchConfig())
    }

    private func waitForSearch() async {
        await waitUntil(viewModel.$viewState) { $0 != .loading }
    }

    private func waitForLoadMore(_ section: UnifiedSearchEntity) async {
        await waitUntil(viewModel.$loadingMoreSections) { !$0.contains(section) }
    }

    private func waitForReload(_ section: UnifiedSearchEntity) async {
        await waitUntil(viewModel.$reloadingSections) { !$0.contains(section) }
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
}

@MainActor private final class UserChannelUnifiedSearchViewModel: UnifiedSearchViewModel {
    let userChannelController: ChatChannelController

    init(controller: ChatUnifiedSearchController, userChannelController: ChatChannelController) {
        self.userChannelController = userChannelController
        super.init(controller: controller)
    }

    override func directMessageChannelController(for user: ChatUser) -> ChatChannelController? {
        userChannelController
    }
}

private final class SynchronizingChannelController_Mock: ChatChannelController_Mock, @unchecked Sendable {
    var loadedChannel: ChatChannel?
    var synchronizeError: Error?

    static func make(client: ChatClient) -> SynchronizingChannelController_Mock {
        SynchronizingChannelController_Mock(
            channelQuery: .init(cid: .unique),
            channelListQuery: nil,
            client: client
        )
    }

    override func synchronize(_ completion: (@MainActor (Error?) -> Void)? = nil) {
        super.synchronize(completion)
        if let loadedChannel {
            channel_mock = loadedChannel
        }
        let error = synchronizeError
        DispatchQueue.main.async {
            completion?(error)
        }
    }
}

@MainActor private final class CustomSectionsUnifiedSearchViewModel: UnifiedSearchViewModel {
    var showsCustomSectionResults = false
    var loadingCustomSections = false

    override func search() {
        super.search()
        hasCustomSectionResults = showsCustomSectionResults
        isLoadingCustomSections = loadingCustomSections
    }
}
