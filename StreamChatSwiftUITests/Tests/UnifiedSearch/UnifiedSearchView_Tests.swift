//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatCommonUI
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class UnifiedSearchView_Tests: StreamChatTestCase {
    private let size = CGSize(width: 402, height: 812)
    private var unifiedSearch: UnifiedSearch_Mock!
    private var viewModel: UnifiedSearchViewModel!

    override func setUp() {
        super.setUp()
        streamChat?.utils.messageTimestampFormatter = FixedMessageTimestampFormatter()
        unifiedSearch = .mock(client: chatClient)
        viewModel = UnifiedSearchViewModel(
            unifiedSearch: unifiedSearch,
            config: UnifiedSearchConfig(isUserSearchEnabled: true)
        )
    }

    override func tearDown() {
        viewModel?.searchTask?.cancel()
        viewModel?.sectionTasks.values.forEach { $0.cancel() }
        viewModel = nil
        unifiedSearch = nil
        super.tearDown()
    }

    // MARK: - States

    func test_unifiedSearchView_emptyQuery() {
        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_emptyQuery_whenUsersAreDisabled() {
        viewModel = UnifiedSearchViewModel(unifiedSearch: unifiedSearch, config: UnifiedSearchConfig())

        AssertSnapshot(makeView(), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_loading() {
        unifiedSearch.searchHandler = { _ in
            try await Task.sleep(nanoseconds: 60 * NSEC_PER_SEC)
            return .mock()
        }

        viewModel.searchText = "Mateo"

        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_results() async {
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))

        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_results_whenUsersAreDisabled() async {
        viewModel = UnifiedSearchViewModel(unifiedSearch: unifiedSearch, config: UnifiedSearchConfig())

        await search("Mateo", results: .mock(messages: messages(count: 8), channels: channels))

        AssertSnapshot(makeView(), variants: [.defaultLight], size: size)
    }

    func test_unifiedSearchView_noResults() async {
        await search("Mateoo", results: .mock(messages: .mock(), users: .mock(), channels: .mock()))

        AssertSnapshot(makeView(), size: size)
    }

    func test_unifiedSearchView_requestFailed() async {
        unifiedSearch.searchResult = .failure(ClientError("Offline"))
        viewModel.searchText = "Mateo"
        await viewModel.searchTask?.value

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

    func test_unifiedSearchView_queryTooLong() async {
        await search(
            "Mateo said the Q4 numbers are in the deck we shared on Monday with the growth team",
            results: .mock(messages: messages(count: 3), users: users, channels: channels)
        )

        AssertSnapshot(makeView(), size: size)
    }

    // MARK: - See All

    func test_unifiedSearchSectionListView_messages_loadingMore() async {
        unifiedSearch.loadMoreHandler = { _, _ in
            try await Task.sleep(nanoseconds: 60 * NSEC_PER_SEC)
            return .mock()
        }
        await search("Mateo", results: .mock(messages: messages(count: 8, hasMoreItems: true)))

        AssertSnapshot(makeSectionListView(.messages), size: size)
    }

    func test_unifiedSearchSectionListView_messages_loadMoreFailed() async {
        unifiedSearch.loadMoreResult = .failure(UnifiedSearchSectionError(code: .backendTimeout, message: "Timeout"))
        await search("Mateo", results: .mock(messages: messages(count: 3, hasMoreItems: true)))
        viewModel.loadMore(.messages)
        await viewModel.sectionTasks[.messages]?.value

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

    // MARK: - Channel List

    func test_channelListUnifiedSearchView_results() async {
        await search("Mateo", results: .mock(messages: messages(count: 3), users: users, channels: channels))

        let view = NavigationContainerView(embedInNavigationView: true) {
            ChannelListUnifiedSearchView(
                options: ChannelListUnifiedSearchViewOptions(searchText: "Mateo"),
                viewModel: self.viewModel
            )
        }
        .applySize(size)

        AssertSnapshot(view, variants: [.defaultLight], size: size)
    }

    // MARK: - Helpers

    private func makeView() -> some View {
        UnifiedSearchView(viewModel: self.viewModel, onCancel: {})
            .applySize(size)
    }

    private func makeSectionListView(_ section: UnifiedSearchEntity) -> some View {
        NavigationContainerView(embedInNavigationView: true) {
            UnifiedSearchSectionListView(factory: DefaultViewFactory.shared, viewModel: self.viewModel, section: section)
        }
        .applySize(size)
    }

    private func search(_ text: String, results: UnifiedSearchResults) async {
        unifiedSearch.searchResult = .success(results)
        viewModel.searchText = text
        await viewModel.searchTask?.value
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
        let all: [(ChatUser, String)] = [
            (elena, "Mateo shared the Q4 numbers in the deck"),
            (maya, "Can you ask Mateo about the launch date?"),
            (wesley, "Pairing with Mateo on the crash fix today"),
            (lina, "The specs from Mateo are in the Figma file"),
            (maya, "The team of Mateo owns the onboarding flow for the new app"),
            (elena, "Mateo said the venue is booked"),
            (wesley, "Who's collecting for the gift for Mateo?"),
            (lina, "Mateo, can you review the draft?")
        ]
        let channel = ChatChannel.mock(cid: .unique, name: "Team Mateo")
        let items = all.prefix(count).enumerated().map { index, item in
            UnifiedSearchMessageResult.mock(
                message: .mock(
                    id: "message-\(index)",
                    cid: channel.cid,
                    text: item.1,
                    author: item.0,
                    createdAt: Date(timeIntervalSince1970: TimeInterval(index))
                ),
                channel: channel
            )
        }
        return .mock(items: items, hasMoreItems: hasMoreItems)
    }

    private func imageURL(_ name: String) -> URL? {
        URL(string: "https://example.com/\(name).png")
    }
}

private final class FixedMessageTimestampFormatter: MessageTimestampFormatter {
    private let texts = ["14:20", "Yesterday", "Mon", "12 Nov", "7 Nov", "5 Nov", "3 Nov", "28 Oct"]

    func format(_ date: Date) -> String {
        let index = Int(date.timeIntervalSince1970)
        return texts.indices.contains(index) ? texts[index] : ""
    }
}
