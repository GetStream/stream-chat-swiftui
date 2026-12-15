//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import StreamChatSwiftUI
import SwiftUI

struct DemoMessagePlayedReceiptView: View {
    let options: MessagePlayedReceiptViewOptions

    @State private var isShowingPlayedMarks = false

    var body: some View {
        Button {
            isShowingPlayedMarks = true
        } label: {
            MessagePlayedReceiptView(
                playedCount: options.message.markGroups[.played]?.count ?? 0,
                isOneToOne: options.channel.memberCount == 2,
                usesInvertedStyle: options.usesInvertedStyle
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows who played the message")
        .sheet(isPresented: $isShowingPlayedMarks) {
            NavigationView {
                PlayedMarksView(cid: options.channel.cid, messageId: options.message.id)
            }
        }
    }
}

struct PlayedMarksView: View {
    @StateObject private var viewModel: PlayedMarksViewModel
    @Environment(\.dismiss) private var dismiss

    init(cid: ChannelId, messageId: MessageId) {
        _viewModel = StateObject(wrappedValue: PlayedMarksViewModel(cid: cid, messageId: messageId))
    }

    var body: some View {
        List {
            ForEach(viewModel.marks, id: \.userId) { mark in
                HStack(spacing: 12) {
                    if let user = mark.user {
                        UserAvatar(user: user, size: 40)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mark.user?.name ?? mark.userId)
                            .font(.headline)
                        Text(mark.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            if viewModel.error != nil {
                Button("Couldn't load. Tap to retry.") {
                    viewModel.loadNextPage()
                }
            } else if viewModel.hasMore {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .onAppear {
                    viewModel.loadNextPage()
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Played by")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") {
                    dismiss()
                }
            }
        }
    }
}

@MainActor final class PlayedMarksViewModel: ObservableObject {
    @Published private(set) var marks: [MessageMark] = []
    @Published private(set) var error: Error?
    @Published private(set) var hasMore = true

    private let messageController: ChatMessageController
    private var next: String?
    private var isLoading = false

    init(cid: ChannelId, messageId: MessageId) {
        messageController = InjectedValues[\.chatClient].messageController(cid: cid, messageId: messageId)
    }

    func loadNextPage() {
        guard !isLoading, hasMore else { return }
        isLoading = true
        error = nil
        messageController.loadMarks(type: .played, next: next) { [weak self] result in
            guard let self else { return }
            isLoading = false
            switch result {
            case let .success(page):
                marks.append(contentsOf: page.marks)
                next = page.next
                hasMore = page.next != nil
            case let .failure(error):
                self.error = error
            }
        }
    }
}
