//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor final class PlayedReceiptMarker_Tests: StreamChatTestCase {
    private var marker: PlayedReceiptMarker!
    private let cid = ChannelId(type: .messaging, id: "played-receipts")

    override func setUp() {
        super.setUp()
        marker = PlayedReceiptMarker()
    }

    override func tearDown() {
        marker = nil
        chatClient.mockAPIClient.cleanUp()
        super.tearDown()
    }

    func test_messageFromOtherUser_marksPlayed() {
        let message = makeMessage()

        marker.messageDidPlay(message)

        let endpoint = chatClient.mockAPIClient.waitForRequest()
        XCTAssertEqual(endpoint?.path.value, EndpointPath.createMessageMark(id: message.id).value)
        XCTAssertEqual((endpoint?.body?.encodable as? CreateMessageMarkRequest)?.type, "played")
    }

    func test_playingTwice_marksPlayedOnce() {
        let message = makeMessage()

        marker.messageDidPlay(message)
        marker.messageDidPlay(message)

        chatClient.mockAPIClient.waitForRequest()
        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    func test_whenCurrentUserChanges_marksPlayedAgain() {
        let message = makeMessage()

        marker.messageDidPlay(message)
        chatClient.mockAPIClient.waitForRequest()
        chatClient.mockAuthenticationRepository.mockedCurrentUserId = .unique
        marker.messageDidPlay(message)
        chatClient.mockAPIClient.waitForRequest()

        XCTAssertEqual(markRequestCount(for: message.id), 2)
    }

    func test_whenMarkFails_marksPlayedAgainOnNextPlay() {
        let message = makeMessage()
        marker.messageDidPlay(message)
        chatClient.mockAPIClient.waitForRequest()

        chatClient.mockAPIClient.test_simulateResponse(Result<CreateMessageMarkResponse, Error>.failure(TestError()))
        let retried = expectation(description: "mark request sent again")
        DispatchQueue.main.async {
            self.marker.messageDidPlay(message)
            retried.fulfill()
        }
        wait(for: [retried], timeout: defaultTimeout)
        chatClient.mockAPIClient.waitForRequest()

        XCTAssertEqual(markRequestCount(for: message.id), 2)
    }

    // MARK: - Videos

    func test_videoOfTheGalleryMessage_marksThatMessagePlayed() {
        let message = makeMessage()

        marker.videoDidPlay(attachmentId: AttachmentId(cid: cid, messageId: message.id, index: 0), message: message)

        chatClient.mockAPIClient.waitForRequest()
        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    func test_videoOfAnotherMessage_marksTheMessageOfTheVideoPlayed() {
        let galleryMessage = makeMessage()
        let videoMessageId: MessageId = .unique

        marker.videoDidPlay(attachmentId: AttachmentId(cid: cid, messageId: videoMessageId, index: 0), message: galleryMessage)

        chatClient.mockAPIClient.waitForRequest()
        XCTAssertEqual(markRequestCount(for: videoMessageId), 1)
        XCTAssertEqual(markRequestCount(for: galleryMessage.id), 0)
    }

    func test_videoWithoutAttachmentId_marksTheGalleryMessagePlayed() {
        let message = makeMessage()

        marker.videoDidPlay(attachmentId: nil, message: message)

        chatClient.mockAPIClient.waitForRequest()
        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    // MARK: - Helpers

    private func markRequestCount(for messageId: MessageId) -> Int {
        let path = EndpointPath.createMessageMark(id: messageId).value
        return chatClient.mockAPIClient.request_allRecordedCalls.filter { $0.endpoint.path.value == path }.count
    }

    private func makeMessage() -> ChatMessage {
        ChatMessage.mock(
            id: .unique,
            cid: cid,
            text: "",
            author: .mock(id: "other-user"),
            attachments: ChatChannelTestHelpers.voiceRecordingAttachments
        )
    }
}
