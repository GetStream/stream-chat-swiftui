//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Combine
import StreamChat
import StreamChatLogsUI
import StreamChatSwiftUI
import SwiftUI

@main
struct DemoAppSwiftUIApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

@MainActor
struct RootView: View {
    @ObservedObject var appState = AppState.shared
    @ObservedObject var notificationsHandler = NotificationsHandler.shared

    var channelListController: ChatChannelListController? {
        appState.channelListController
    }

    var channelListSearchType: ChannelListSearchType {
        AppConfiguration.default.channelListSearchType.resolved
    }

    var body: some View {
        Group {
            switch appState.userState {
            case .launchAnimation:
                StreamLogoLaunch()
            case .notLoggedIn:
                LoginView()
            case .loggedIn:
                TabView {
                    channelListView()
                        .tabItem { Label("Chat", systemImage: "message") }
                        .badge(appState.unreadCount.channels)
                    threadListView()
                        .tabItem { Label("Threads", systemImage: "text.bubble") }
                        .badge(appState.unreadCount.threads)
                    scheduledListView()
                        .tabItem { Label("Scheduled", systemImage: "clock") }
                    GroupedQAView(
                        chatClient: appState.chatClient,
                        groupUnreadCount: appState.unreadChannelCountsByGroup["current"] ?? 0
                    )
                    .tabItem { Label("Grouped", systemImage: "tray.full") }
                    .badge(appState.unreadChannelCountsByGroup["current"] ?? 0)
                }
                .id(appState.contentIdentifier)
            }
        }
        .onChange(of: appState.userState) { newValue in
            if newValue == .loggedIn {
                notificationsHandler.setupRemoteNotifications()
            }
        }
    }

    func channelListView() -> ChatChannelListView<DemoAppFactory> {
        if notificationsHandler.notificationChannelId != nil {
            ChatChannelListView(
                viewFactory: DemoAppFactory.shared,
                channelListController: channelListController,
                selectedChannelId: notificationsHandler.notificationChannelId,
                searchType: channelListSearchType
            )
        } else {
            ChatChannelListView(
                viewFactory: DemoAppFactory.shared,
                channelListController: channelListController,
                searchType: channelListSearchType
            )
        }
    }

    func threadListView() -> ChatThreadListView<DemoAppFactory> {
        ChatThreadListView(viewFactory: DemoAppFactory.shared)
    }

    func scheduledListView() -> ScheduledMessageListView<DemoAppFactory> {
        ScheduledMessageListView(viewFactory: DemoAppFactory.shared, title: "Scheduled")
    }
}

@MainActor class AppState: ObservableObject, CurrentChatUserControllerDelegate {
    @Injected(\.chatClient) var chatClient: ChatClient

    // Recreate the content view when channel query changes.
    @Published private(set) var contentIdentifier: String = ""
    
    @Published var userState: UserState = .launchAnimation
    @Published var unreadCount: UnreadCount = .noUnread
    @Published var unreadChannelCountsByGroup: [String: Int] = [:]

    private(set) var channelListController: ChatChannelListController?
    private(set) var currentUserController: CurrentChatUserController?
    private var cancellables = Set<AnyCancellable>()

    static let shared = AppState()

    private init() {
        $userState
            .removeDuplicates()
            .filter { $0 == .notLoggedIn }
            .sink { [weak self] _ in
                self?.didLogout()
            }
            .store(in: &cancellables)
        $userState
            .removeDuplicates()
            .filter { $0 == .loggedIn }
            .sink { [weak self] _ in
                self?.didLogin()
            }
            .store(in: &cancellables)
    }
    
    private func didLogout() {
        LogViewer.showsFloatingButton = false
        channelListController = nil
        currentUserController = nil
    }
    
    private func didLogin() {
        LogViewer.showsFloatingButton = true
        setChannelQueryIdentifier(.initial)
        
        currentUserController = chatClient.currentUserController()
        currentUserController?.delegate = self
        currentUserController?.synchronize()
    }
    
    func setChannelQueryIdentifier(_ identifier: ChannelListQueryIdentifier) {
        let query = AppState.channelListQuery(forIdentifier: identifier, chatClient: chatClient)
        channelListController = chatClient.channelListController(query: query)
        contentIdentifier = identifier.rawValue
    }

    func currentUserController(_ controller: CurrentChatUserController, didChangeCurrentUserUnreadCount: UnreadCount) {
        guard unreadCount != didChangeCurrentUserUnreadCount else { return }
        unreadCount = didChangeCurrentUserUnreadCount
        let totalUnreadBadge = unreadCount.channels + unreadCount.threads
        if #available(iOS 16.0, *) {
            UNUserNotificationCenter.current().setBadgeCount(totalUnreadBadge)
        } else {
            UIApplication.shared.applicationIconBadgeNumber = totalUnreadBadge
        }
    }

    func currentUserController(_ controller: CurrentChatUserController, didChangeCurrentUser: EntityChange<CurrentChatUser>) {
        let updated = didChangeCurrentUser.item.unreadChannelCountsByGroup ?? [:]
        if unreadChannelCountsByGroup != updated {
            unreadChannelCountsByGroup = updated
        }
    }
}

enum UserState {
    case launchAnimation
    case notLoggedIn
    case loggedIn
}

extension AppState {
    private static func channelListQuery(
        forIdentifier identifier: ChannelListQueryIdentifier,
        chatClient: ChatClient
    ) -> ChannelListQuery {
        guard let currentUserId = chatClient.currentUserId else { fatalError("Not logged in") }
        switch identifier {
        case .initial:
            var sort: [Sorting<ChannelListSortingKey>] = [Sorting(key: .default)]
            if AppConfiguration.default.isChannelPinningFeatureEnabled {
                sort.insert(Sorting(key: .pinnedAt), at: 0)
            }
            return ChannelListQuery(
                filter: .containMembers(userIds: [currentUserId]),
                sort: sort
            )
        case .archived:
            return ChannelListQuery(
                filter: .and([
                    .containMembers(userIds: [currentUserId]),
                    .equal(.archived, to: true)
                ])
            )
        case .pinned:
            return ChannelListQuery(
                filter: .and([
                    .containMembers(userIds: [currentUserId]),
                    .equal(.pinned, to: true)
                ])
            )
        }
    }
}

@MainActor
private final class GroupedQAViewModel: ObservableObject {
    private let chatClient: ChatClient
    private let currentList: AnyObject
    private let allList: AnyObject
    private let currentState: ChannelListState
    private let allState: ChannelListState
    private var cancellables: Set<AnyCancellable> = []
    @Published var statusText = "Loading…"

    var currentChannels: [ChatChannel] { currentState.channels }
    var allChannels: [ChatChannel] { allState.channels }

    init(chatClient: ChatClient) {
        self.chatClient = chatClient
        let current = chatClient.makeChannelList(with: "current")
        let all = chatClient.makeChannelList(with: "all")
        currentList = current
        allList = all
        currentState = current.state
        allState = all.state

        currentState.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        allState.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    func load() async {
        do {
            // Load "all" (limit 10) so Beta (Soft Unread) is cached & watched locally,
            // then load filtered "current" (limit 1) so only Alpha (Read) is on page 1
            // while Beta (Soft Unread) remains not-loaded in "current".
            _ = try await chatClient.queryGroupedChannels(
                with: GroupedChannelsQuery(
                    groups: [.init(key: "all")],
                    sort: [.init(key: .queryTimestamp)],
                    limit: 10,
                    watch: true
                )
            )
            _ = try await chatClient.queryGroupedChannels(
                with: GroupedChannelsQuery(
                    groups: [
                        .init(
                            key: "current",
                            filter: .greaterOrEqual(.queryTimestamp, than: .daysAgo(14))
                        )
                    ],
                    sort: [.init(key: .queryTimestamp)],
                    limit: 1,
                    watch: true
                )
            )
            statusText = "Filtered \"current\" loaded (limit: 1)"
        } catch {
            statusText = "Error: \(error.localizedDescription)"
        }
    }
}

private struct GroupedQAView: View {
    @StateObject private var viewModel: GroupedQAViewModel
    let groupUnreadCount: Int

    init(chatClient: ChatClient, groupUnreadCount: Int) {
        _viewModel = StateObject(wrappedValue: GroupedQAViewModel(chatClient: chatClient))
        self.groupUnreadCount = groupUnreadCount
    }

    var body: some View {
        NavigationView {
            List {
                Section("Filtered Group: \"current\"") {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Group Unread Badge")
                                .font(.headline)
                            Text(viewModel.statusText)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text("\(groupUnreadCount)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(groupUnreadCount > 1 ? Color.red : Color.blue)
                            .clipShape(Capsule())
                            .accessibilityIdentifier("groupedUnreadBadge")
                            .accessibilityLabel("Group current unread count \(groupUnreadCount)")
                    }
                    HStack {
                        Text("Actual unread in \"current\"")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        let actualUnread = viewModel.allChannels.filter {
                            $0.extraData["group"]?.stringValue == "current" && $0.isUnread
                        }.count
                        Text("\(actualUnread)")
                            .font(.subheadline.bold())
                            .accessibilityIdentifier("actualUnreadCount")
                    }
                }

                Section("Loaded in \"current\" (\(viewModel.currentChannels.count))") {
                    ForEach(viewModel.currentChannels) { channel in
                        channelRow(channel)
                    }
                }

                Section("All channels in \"current\" (reference)") {
                    ForEach(viewModel.allChannels.filter { $0.extraData["group"]?.stringValue == "current" }) { channel in
                        channelRow(channel)
                    }
                }
            }
            .navigationTitle("Grouped QA")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Reload") {
                        Task { await viewModel.load() }
                    }
                }
            }
            .task {
                await viewModel.load()
            }
        }
    }

    @ViewBuilder
    private func channelRow(_ channel: ChatChannel) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(channel.name ?? channel.cid.id)
                    .font(.body.weight(.semibold))
                Text(channel.latestMessages.first?.text ?? "No messages")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if channel.unreadCount.messages > 0 {
                Text("\(channel.unreadCount.messages)")
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.blue)
                    .clipShape(Capsule())
            } else if channel.softUnread {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 10, height: 10)
                    .accessibilityLabel("Marked as unread")
            } else {
                Text("Read")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}
