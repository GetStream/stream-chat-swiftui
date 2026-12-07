//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
import XCTest

@MainActor final class VoiceRecordingTranscriptViewModel_Tests: StreamChatTestCase {
    override func setUp() {
        super.setUp()

        setVoiceTranscriptOptions(VoiceTranscriptOptions())
    }

    // MARK: - Presentation

    func test_transcript_isTheTranscriptOfTheAttachment() {
        let transcript = VoiceTranscript(status: .completed, text: "Hello")

        let viewModel = makeViewModel(transcript: transcript)

        XCTAssertEqual(viewModel.transcript, transcript)
    }

    func test_isSentByCurrentUser_comesFromTheMessage() {
        XCTAssertTrue(makeViewModel(transcript: nil, isSentByCurrentUser: true).isSentByCurrentUser)
        XCTAssertFalse(makeViewModel(transcript: nil, isSentByCurrentUser: false).isSentByCurrentUser)
    }

    func test_displayState_withoutTranscript_isTranscribe() {
        XCTAssertEqual(makeViewModel(transcript: nil).displayState, .transcribe)
    }

    func test_displayState_mapsTheTranscript() {
        let cases: [(VoiceTranscript, VoiceTranscriptDisplayState)] = [
            (VoiceTranscript(status: .pending), .transcribing),
            (VoiceTranscript(status: .failed, failureReason: .tooLarge), .unavailable),
            (VoiceTranscript(status: .completed, text: "  "), .noSpeech),
            (VoiceTranscript(status: .completed), .noSpeech),
            (VoiceTranscript(status: .completed, text: " Hello\n"), .transcribed(text: "Hello")),
            (VoiceTranscript(status: "processing", text: "Hello"), .transcribed(text: "Hello")),
            (VoiceTranscript(status: "processing"), .unavailable)
        ]

        for (transcript, expectedState) in cases {
            XCTAssertEqual(makeViewModel(transcript: transcript).displayState, expectedState, transcript.status.rawValue)
        }
    }

    func test_displayState_usesTheOverriddenTranscript() {
        let viewModel = CustomTranscriptViewModel(options: makeOptions(transcript: nil))

        XCTAssertEqual(viewModel.displayState, .transcribed(text: "Custom transcript"))
    }

    func test_displayState_canBeOverridden() {
        let viewModel = CustomDisplayStateViewModel(options: makeOptions(transcript: nil))

        XCTAssertEqual(viewModel.displayState, .unavailable)
    }

    func test_displayState_transcribed_carriesTheText() {
        XCTAssertEqual(VoiceTranscriptDisplayState.transcribed(text: "Hello").text, "Hello")
        XCTAssertEqual(VoiceTranscriptDisplayState.transcribed(text: "Hello").rawValue, "transcribed")
        XCTAssertEqual(VoiceTranscriptDisplayState.transcribed(text: "Hello"), .transcribed(text: "Hello"))
        XCTAssertNotEqual(VoiceTranscriptDisplayState.transcribed(text: "Hello"), .transcribed(text: "Bye"))
        XCTAssertNil(VoiceTranscriptDisplayState.transcribe.text)
    }

    func test_displayState_customState_isNotABuiltInState() {
        let custom = VoiceTranscriptDisplayState(rawValue: "custom")

        XCTAssertNil(custom.text)
        XCTAssertFalse([.transcribe, .transcribing, .unavailable, .noSpeech, .transcribed(text: "custom")].contains(custom))
    }

    func test_characterLimit_comesFromTheOptions() {
        setVoiceTranscriptOptions(VoiceTranscriptOptions(characterLimit: 20))

        XCTAssertEqual(makeViewModel(transcript: nil).characterLimit, 20)
    }

    func test_languagesText_whenShowLanguagesIsDisabled_isNil() {
        let viewModel = makeViewModel(
            transcript: VoiceTranscript(status: .completed, text: "Hello", languages: [.init(code: "en")])
        )

        XCTAssertNil(viewModel.languagesText)
    }

    func test_languagesText_whenShowLanguagesIsEnabled_listsTheLanguages() {
        setVoiceTranscriptOptions(VoiceTranscriptOptions(showLanguages: true))
        let transcript = VoiceTranscript(status: .completed, text: "Hello", languages: [.init(code: "en")])

        let viewModel = makeViewModel(transcript: transcript)

        XCTAssertEqual(viewModel.languagesText, transcript.languagesDescription())
    }

    // MARK: - Transcribe

    func test_messageController_isTheControllerOfTheMessage() throws {
        let viewModel = makeViewModel(transcript: nil)

        let messageController = try XCTUnwrap(viewModel.makeMessageController())

        XCTAssertEqual(messageController.cid, viewModel.message.cid)
        XCTAssertEqual(messageController.messageId, viewModel.message.id)
    }

    func test_transcribe_requestsTheTranscriptWithTheMessageController() {
        let viewModel = makeViewModel(transcript: nil)
        let messageController = mockMessageController(of: viewModel)

        viewModel.transcribe()

        XCTAssertEqual(messageController.transcribeCompletions.count, 1)
    }

    func test_transcribe_whenTheRequestSucceeds_reportsNoFailure() {
        let viewModel = FailureRecordingViewModel(options: makeOptions(transcript: nil))
        let messageController = mockMessageController(of: viewModel)

        viewModel.transcribe()
        messageController.transcribeCompletions.first?(nil)

        XCTAssertTrue(viewModel.failures.isEmpty)
    }

    func test_transcribe_whenTheRequestFails_reportsTheFailure() {
        let viewModel = FailureRecordingViewModel(options: makeOptions(transcript: nil))
        let messageController = mockMessageController(of: viewModel)

        viewModel.transcribe()
        messageController.transcribeCompletions.first?(TestError())

        XCTAssertEqual(viewModel.failures.count, 1)
        XCTAssertTrue(viewModel.failures.first is TestError)
    }

    func test_transcribe_whenTheMessageIsAlreadyTranscribed_reportsNoFailure() {
        let viewModel = FailureRecordingViewModel(options: makeOptions(transcript: nil))
        let messageController = mockMessageController(of: viewModel)

        viewModel.transcribe()
        messageController.transcribeCompletions.first?(ClientError.MessageAlreadyTranscribed())

        XCTAssertTrue(viewModel.failures.isEmpty)
    }

    // MARK: - Private

    private func setVoiceTranscriptOptions(_ options: VoiceTranscriptOptions) {
        streamChat = StreamChat(
            chatClient: chatClient,
            utils: Utils(messageListConfig: MessageListConfig(voiceTranscriptOptions: options))
        )
    }

    private func makeViewModel(
        transcript: VoiceTranscript?,
        isSentByCurrentUser: Bool = false
    ) -> VoiceRecordingTranscriptViewModel {
        VoiceRecordingTranscriptViewModel(
            options: makeOptions(transcript: transcript, isSentByCurrentUser: isSentByCurrentUser)
        )
    }

    private func makeOptions(
        transcript: VoiceTranscript?,
        isSentByCurrentUser: Bool = false
    ) -> VoiceRecordingTranscriptViewOptions {
        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "",
            author: .mock(id: .unique),
            attachments: ChatChannelTestHelpers.voiceRecordingAttachments(count: 1, voiceTranscript: transcript),
            isSentByCurrentUser: isSentByCurrentUser
        )
        return VoiceRecordingTranscriptViewOptions(message: message, attachment: message.voiceRecordingAttachments[0])
    }

    private func mockMessageController(of viewModel: VoiceRecordingTranscriptViewModel) -> ChatMessageControllerSUI_Mock {
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: viewModel.message.cid,
            messageId: viewModel.message.id
        )
        viewModel.messageController = messageController
        return messageController
    }
}

private final class CustomTranscriptViewModel: VoiceRecordingTranscriptViewModel {
    override var transcript: VoiceTranscript? {
        VoiceTranscript(status: .completed, text: "Custom transcript")
    }
}

private final class CustomDisplayStateViewModel: VoiceRecordingTranscriptViewModel {
    override var displayState: VoiceTranscriptDisplayState { .unavailable }
}

private final class FailureRecordingViewModel: VoiceRecordingTranscriptViewModel {
    var failures: [Error] = []

    override func transcriptionFailed(with error: Error) {
        failures.append(error)
    }
}
