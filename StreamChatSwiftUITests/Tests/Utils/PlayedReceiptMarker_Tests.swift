//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor final class PlayedReceiptMarker_Tests: StreamChatTestCase {
    private var marker: PlayedReceiptMarker!
    private var channel: ChatChannel?
    private var storedMessages = [MessageId: ChatMessage]()
    private let cid = ChannelId(type: .messaging, id: "played-receipts")

    override func setUp() {
        super.setUp()
        channel = makeChannel()
        marker = PlayedReceiptMarker(
            channel: { [unowned self] _ in channel },
            message: { [unowned self] _, messageId in storedMessages[messageId] }
        )
    }

    override func tearDown() {
        marker = nil
        channel = nil
        storedMessages = [:]
        chatClient.mockAPIClient.cleanUp()
        super.tearDown()
    }

    func test_messageFromOtherUser_marksPlayed() {
        let message = makeMessage()

        marker.messageDidPlay(message)

        XCTAssertEqual(markRequestCount(for: message.id), 1)
        XCTAssertEqual(chatClient.mockAPIClient.request_endpoint?.method, .post)
    }

    func test_playingTwice_marksPlayedOnce() {
        let message = makeMessage()

        marker.messageDidPlay(message)
        marker.messageDidPlay(message)

        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    func test_whenCurrentUserChanges_marksPlayedAgain() {
        let message = makeMessage()

        marker.messageDidPlay(message)
        chatClient.mockAuthenticationRepository.mockedCurrentUserId = .unique
        marker.messageDidPlay(message)

        XCTAssertEqual(markRequestCount(for: message.id), 2)
    }

    func test_whenMarkFails_marksPlayedAgainOnNextPlay() {
        let message = makeMessage()
        marker.messageDidPlay(message)

        chatClient.mockAPIClient.test_simulateResponse(Result<CreateMessageMarkResponse, Error>.failure(TestError()))
        let retried = expectation(description: "mark request sent again")
        DispatchQueue.main.async {
            self.marker.messageDidPlay(message)
            retried.fulfill()
        }
        wait(for: [retried], timeout: defaultTimeout)

        XCTAssertEqual(markRequestCount(for: message.id), 2)
    }

    func test_withoutCapability_doesNotMarkPlayed() {
        channel = makeChannel(ownCapabilities: [])

        marker.messageDidPlay(makeMessage())

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_whenChannelTypeHasNoPlayedMark_doesNotMarkPlayed() {
        channel = makeChannel(markTypes: ["acme.viewed"])

        marker.messageDidPlay(makeMessage())

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_whenChannelIsNotLoaded_marksPlayed() {
        channel = nil
        let message = makeMessage()

        marker.messageDidPlay(message)

        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    func test_ownMessage_doesNotMarkPlayed() {
        marker.messageDidPlay(makeMessage(isSentByCurrentUser: true))

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_messageAlreadyPlayed_doesNotMarkPlayed() {
        marker.messageDidPlay(makeMessage(isPlayedByCurrentUser: true))

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    // MARK: - Videos

    func test_videoOfTheGalleryMessage_marksThatMessagePlayed() {
        let message = makeMessage()

        marker.videoDidPlay(attachmentId: AttachmentId(cid: cid, messageId: message.id, index: 0), message: message)

        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    func test_videoOfAnotherMessage_marksTheMessageOfTheVideoPlayed() {
        let galleryMessage = makeMessage()
        let videoMessage = makeMessage()
        storedMessages[videoMessage.id] = videoMessage

        marker.videoDidPlay(attachmentId: AttachmentId(cid: cid, messageId: videoMessage.id, index: 0), message: galleryMessage)

        XCTAssertEqual(markRequestCount(for: videoMessage.id), 1)
        XCTAssertEqual(markRequestCount(for: galleryMessage.id), 0)
    }

    func test_videoOfAnotherOwnMessage_doesNotMarkPlayed() {
        let videoMessage = makeMessage(isSentByCurrentUser: true)
        storedMessages[videoMessage.id] = videoMessage

        marker.videoDidPlay(attachmentId: AttachmentId(cid: cid, messageId: videoMessage.id, index: 0), message: makeMessage())

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_videoOfMessageThatIsNotLoaded_marksPlayed() {
        let messageId: MessageId = .unique

        marker.videoDidPlay(attachmentId: AttachmentId(cid: cid, messageId: messageId, index: 0), message: nil)

        XCTAssertEqual(markRequestCount(for: messageId), 1)
    }

    func test_videoWithoutAttachmentId_marksTheGalleryMessagePlayed() {
        let message = makeMessage()

        marker.videoDidPlay(attachmentId: nil, message: message)

        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    // MARK: - Helpers

    private func markRequestCount(for messageId: MessageId) -> Int {
        let path = EndpointPath.createMessageMark(id: messageId).value
        return chatClient.mockAPIClient.request_allRecordedCalls.filter { $0.endpoint.path.value == path }.count
    }

    private func makeChannel(
        markTypes: [MessageMarkType] = [.played],
        ownCapabilities: Set<ChannelCapability> = [.sendMessageMark]
    ) -> ChatChannel {
        .mock(cid: cid, config: .mock(markTypes: markTypes), ownCapabilities: ownCapabilities)
    }

    private func makeMessage(
        isSentByCurrentUser: Bool = false,
        isPlayedByCurrentUser: Bool = false
    ) -> ChatMessage {
        let id: MessageId = .unique
        return ChatMessage.mock(
            id: id,
            cid: cid,
            text: "",
            author: .mock(id: isSentByCurrentUser ? Self.currentUserId : "other-user"),
            attachments: ChatChannelTestHelpers.voiceRecordingAttachments,
            isSentByCurrentUser: isSentByCurrentUser,
            currentUserMarks: isPlayedByCurrentUser
                ? [MessageMark(type: .played, messageId: id, userId: Self.currentUserId, createdAt: .unique)]
                : []
        )
    }
}
