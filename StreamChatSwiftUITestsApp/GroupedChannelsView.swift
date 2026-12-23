//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
// `StreamChatSwiftUI` has a `ChannelList` too.
// swiftlint:disable:next duplicate_imports
import class StreamChat.ChannelList
import StreamChatSwiftUI
import SwiftUI

/// Shows the first channel of a filtered channel group next to all the channels of the user, with the
/// unread count of the group. It lets UI tests check channels that count in a group but aren't loaded in it.
struct GroupedChannelsView: View {
    @StateObject private var model = GroupedChannelsModel(client: InjectedValues[\.chatClient])

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text("\(model.groupUnreadCount)")
                    .accessibilityIdentifier("GroupUnreadCount")
                Text("Loaded in the group")
                rows(model.groupChannels, identifier: "GroupedChannelCell")
                Text("All channels")
                rows(model.allChannels, identifier: "AllChannelsCell")
            }
        }
        .task { await model.load() }
    }

    private func rows(_ channels: [ChatChannel], identifier: String) -> some View {
        ForEach(channels) { channel in
            ChatChannelListItem(
                factory: DemoAppFactory.shared,
                channel: channel,
                channelName: channel.name ?? "",
                onItemTap: { _ in }
            )
            .accessibilityIdentifier(identifier)
        }
    }
}

@MainActor
private final class GroupedChannelsModel: ObservableObject, CurrentChatUserControllerDelegate {
    private static let groupKey = "current"

    @Published private(set) var groupChannels = [ChatChannel]()
    @Published private(set) var allChannels = [ChatChannel]()
    @Published private(set) var groupUnreadCount = 0

    private let client: ChatClient
    private let group: ChannelList
    private let all: ChannelList
    private let currentUserController: CurrentChatUserController

    init(client: ChatClient) {
        self.client = client
        group = client.makeChannelList(with: Self.groupKey)
        all = client.makeChannelList(
            with: ChannelListQuery(filter: .containMembers(userIds: [UserCredentials.mock.id]))
        )
        currentUserController = client.currentUserController()
        group.state.$channels.assign(to: &$groupChannels)
        all.state.$channels.assign(to: &$allChannels)
        currentUserController.delegate = self
        currentUserController.synchronize()
    }

    func load() async {
        do {
            try await all.get()
            try await client.queryGroupedChannels(
                with: GroupedChannelsQuery(
                    groups: [.init(key: Self.groupKey, filter: .greaterOrEqual(.queryTimestamp, than: .daysAgo(365)))],
                    sort: [.init(key: .queryTimestamp)],
                    limit: 1
                )
            )
        } catch {
            log.error("Loading the grouped channels failed \(error)")
        }
    }

    func currentUserController(
        _ controller: CurrentChatUserController,
        didChangeCurrentUser change: EntityChange<CurrentChatUser>
    ) {
        groupUnreadCount = change.item.unreadChannelCountsByGroup?[Self.groupKey] ?? 0
    }
}
