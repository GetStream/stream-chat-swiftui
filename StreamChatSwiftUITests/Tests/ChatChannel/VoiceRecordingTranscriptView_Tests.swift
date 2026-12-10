//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
@testable import StreamChatCommonUI
@testable import StreamChatSwiftUI
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class VoiceRecordingTranscriptView_Tests: StreamChatTestCase {
    private let shortText = "Running five minutes late, start without me."
    private let longText = """
    Hey, quick update on the launch. The build is green and QA signed off this morning, \
    so we are good to go from the engineering side. Marketing still needs the final copy \
    for the release notes, and I asked Sam to send it over before lunch. If anything slips \
    we can push the announcement to Thursday, but I would rather keep the date. Let me know \
    what you think and whether you need anything else from me before the call later today. \
    I will also share the dashboard link so everyone can follow the rollout as it happens, \
    and I will ping the support team so they know what to expect from customers.
    """

    private let multilingualText = "Quick update on the Friday brief: la revisión es a las 3 pm, y ich schicke die Zahlen heute Abend."
    private let longSpanishText = """
    Hola equipo, un resumen rápido del informe del viernes. He movido la revisión a las 3 pm y he añadido \
    la sección de precios, así que necesito que le echéis otro vistazo antes de esa hora. También voy a enviar \
    las cifras revisadas esta noche, con los cambios que comentamos ayer en la reunión con el cliente. Si veis \
    algo raro en los números, escribidme directamente y lo corregimos juntos mañana por la mañana.
    """

    override func setUp() {
        super.setUp()

        setVoiceTranscriptOptions(VoiceTranscriptOptions())
    }

    // MARK: - Message

    func test_messageView_completedTranscriptFromParticipant_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: shortText, languages: [.init(code: "en")]),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 160)
    }

    func test_messageView_completedTranscriptFromMe_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: true
        )

        assertMessageSnapshot(message, height: 160)
    }

    func test_messageView_longTranscript_isCutWithViewFullTranscript_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: longText),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 560)
    }

    func test_messageView_completedTranscriptWithText_snapshot() {
        let message = makeVoiceMessage(
            text: "Listen to this",
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: true
        )

        assertMessageSnapshot(message, height: 220)
    }

    func test_messageView_pendingTranscript_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .pending),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 140)
    }

    func test_messageView_failedTranscript_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .failed, failureReason: .tooLarge),
            isSentByCurrentUser: true
        )

        assertMessageSnapshot(message, height: 140)
    }

    func test_messageView_transcriptWithoutSpeech_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: ""),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 140)
    }

    func test_messageView_withoutTranscript_whenCanTranscribe_showsTranscribeFromParticipant_snapshot() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: false)

        assertMessageSnapshot(message, height: 140, canTranscribe: true)
    }

    func test_messageView_withoutTranscript_whenCanTranscribe_showsTranscribeFromMe_snapshot() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: true)

        assertMessageSnapshot(message, height: 140, canTranscribe: true)
    }

    func test_messageView_withoutTranscript_whenCannotTranscribe_snapshot() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: false)

        assertMessageSnapshot(message, height: 110, canTranscribe: false)
    }

    func test_transcriptView_showsTheDisplayStateOfTheViewModel_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: false
        )
        let viewModel = NoSpeechTranscriptViewModel(
            options: VoiceRecordingTranscriptViewOptions(message: message, attachment: message.voiceRecordingAttachments[0])
        )
        let view = VoiceRecordingTranscriptView(viewModel: viewModel)
            .frame(width: defaultScreenSize.width, height: 60)

        AssertSnapshot(view, size: CGSize(width: defaultScreenSize.width, height: 60))
    }

    // MARK: - Languages

    func test_messageView_showLanguages_listsTheDetectedLanguagesFromParticipant_snapshot() {
        setVoiceTranscriptOptions(VoiceTranscriptOptions(showLanguages: true))
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(
                status: .completed,
                text: multilingualText,
                languages: [.init(code: "en"), .init(code: "es"), .init(code: "de")]
            ),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 270)
    }

    func test_messageView_showLanguages_longTranscriptFromMe_listsTheLanguageAboveViewFullTranscript_snapshot() {
        setVoiceTranscriptOptions(VoiceTranscriptOptions(showLanguages: true))
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: longSpanishText, languages: [.init(code: "es")]),
            isSentByCurrentUser: true
        )

        assertMessageSnapshot(message, height: 610)
    }

    func test_messageView_showLanguages_withoutDetectedLanguages_snapshot() {
        setVoiceTranscriptOptions(VoiceTranscriptOptions(showLanguages: true))
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 160)
    }

    func test_languagesDescription_listsTheLanguageNamesInOrder() {
        let transcript = VoiceTranscript(
            status: .completed,
            text: multilingualText,
            languages: [.init(code: "en"), .init(code: "es"), .init(code: "de")]
        )

        XCTAssertEqual(
            transcript.languagesDescription(locale: Locale(identifier: "en_US")),
            "Transcribed in English, Spanish, and German"
        )
    }

    func test_languagesDescription_joinsTwoLanguagesWithAnd() {
        let transcript = VoiceTranscript(
            status: .completed,
            text: multilingualText,
            languages: [.init(code: "en"), .init(code: "es")]
        )

        XCTAssertEqual(
            transcript.languagesDescription(locale: Locale(identifier: "en_US")),
            "Transcribed in English and Spanish"
        )
    }

    func test_languagesDescription_skipsBlankAndRepeatedLanguages() {
        let transcript = VoiceTranscript(
            status: .completed,
            text: shortText,
            languages: [.init(code: "es"), .init(code: " "), .init(code: "es")]
        )

        XCTAssertEqual(transcript.languagesDescription(locale: Locale(identifier: "en_US")), "Transcribed in Spanish")
    }

    func test_languagesDescription_usesTheLocaleOfTheNames() {
        let transcript = VoiceTranscript(status: .completed, text: shortText, languages: [.init(code: "de")])

        XCTAssertEqual(transcript.languagesDescription(locale: Locale(identifier: "de_DE")), "Transcribed in Deutsch")
    }

    func test_languagesDescription_withoutLanguages_isNil() {
        let transcript = VoiceTranscript(status: .completed, text: shortText, languages: [.init(code: "")])

        XCTAssertNil(transcript.languagesDescription(locale: Locale(identifier: "en_US")))
        XCTAssertNil(VoiceTranscript(status: .completed, text: shortText).languagesDescription())
    }

    // MARK: - Full Transcript Sheet

    func test_fullTranscriptSheet_snapshot() {
        let view = VoiceRecordingFullTranscriptView(text: longText)
            .frame(width: defaultScreenSize.width, height: 660)

        AssertSnapshot(view, size: CGSize(width: defaultScreenSize.width, height: 660))
    }

    func test_fullTranscriptSheet_shortTranscript_snapshot() {
        let view = VoiceRecordingFullTranscriptView(text: shortText)
            .frame(width: defaultScreenSize.width, height: 300)

        AssertSnapshot(view, size: CGSize(width: defaultScreenSize.width, height: 300))
    }

    // MARK: - Transcript Text

    func test_transcriptText_whenWithinLimit_isNotTruncated() {
        let text = VoiceTranscriptText("Hello there", characterLimit: 11)

        XCTAssertEqual(text.text, "Hello there")
        XCTAssertFalse(text.isTruncated)
    }

    func test_transcriptText_whenLimitFallsInsideAWord_cutsAtThePreviousWord() {
        let text = VoiceTranscriptText("Hello there friend", characterLimit: 14)

        XCTAssertEqual(text.text, "Hello there…")
        XCTAssertTrue(text.isTruncated)
    }

    func test_transcriptText_whenLimitFallsOnAWordEnd_keepsTheWholeWord() {
        let text = VoiceTranscriptText("Hello there friend", characterLimit: 11)

        XCTAssertEqual(text.text, "Hello there…")
        XCTAssertTrue(text.isTruncated)
    }

    func test_transcriptText_whenFirstWordIsLongerThanLimit_cutsTheWord() {
        let text = VoiceTranscriptText("Supercalifragilistic", characterLimit: 5)

        XCTAssertEqual(text.text, "Super…")
        XCTAssertTrue(text.isTruncated)
    }

    func test_transcriptText_defaultLimit_cutsLongTranscriptWithin400Characters() {
        let text = VoiceTranscriptText(longText, characterLimit: 400)

        XCTAssertTrue(text.isTruncated)
        XCTAssertLessThanOrEqual(text.text.count, 401)
        XCTAssertTrue(longText.hasPrefix(String(text.text.dropLast())))
        XCTAssertTrue(text.text.hasSuffix("…"))
    }

    func test_transcriptText_whenLimitIsNegative_cutsEverything() {
        let text = VoiceTranscriptText("Hello there", characterLimit: -1)

        XCTAssertEqual(text.text, "…")
        XCTAssertTrue(text.isTruncated)
    }

    func test_voiceTranscriptOptions_defaults() {
        let options = MessageListConfig().voiceTranscriptOptions

        XCTAssertEqual(options.characterLimit, 400)
        XCTAssertFalse(options.showLanguages)
    }

    func test_voiceTranscriptOptions_characterLimit_isNeverNegative() {
        XCTAssertEqual(VoiceTranscriptOptions(characterLimit: 20).characterLimit, 20)
        XCTAssertEqual(VoiceTranscriptOptions(characterLimit: -5).characterLimit, 0)
    }

    func test_messageView_usesTheCharacterLimitOfTheOptions_snapshot() {
        setVoiceTranscriptOptions(VoiceTranscriptOptions(characterLimit: 20))
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 160)
    }

    // MARK: - Private

    private func setVoiceTranscriptOptions(_ options: VoiceTranscriptOptions) {
        streamChat = StreamChat(
            chatClient: chatClient,
            utils: Utils(
                mediaLoader: MediaLoader_Mock(),
                messageListConfig: MessageListConfig(voiceTranscriptOptions: options),
                composerConfig: .init(isVoiceRecordingEnabled: true)
            )
        )
    }

    private func makeVoiceMessage(
        text: String = "",
        transcript: VoiceTranscript?,
        isSentByCurrentUser: Bool
    ) -> ChatMessage {
        ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: text,
            author: .mock(id: .unique),
            attachments: ChatChannelTestHelpers.voiceRecordingAttachments(count: 1, voiceTranscript: transcript),
            isSentByCurrentUser: isSentByCurrentUser
        )
    }

    private func assertMessageSnapshot(
        _ message: ChatMessage,
        height: CGFloat,
        canTranscribe: Bool = false,
        line: UInt = #line,
        file: StaticString = #filePath,
        function: String = #function
    ) {
        let view = MessageView(
            factory: DefaultViewFactory.shared,
            message: message,
            contentWidth: defaultScreenSize.width,
            isFirst: true,
            scrolledId: .constant(nil),
            channel: .mockDMChannel(ownCapabilities: canTranscribe ? [.transcribeVoiceMessage] : [])
        )
        .frame(width: defaultScreenSize.width, height: height)
        .padding()

        AssertSnapshot(
            view,
            size: CGSize(width: defaultScreenSize.width, height: height),
            line: line,
            file: file,
            function: function
        )
    }
}

private final class NoSpeechTranscriptViewModel: VoiceRecordingTranscriptViewModel {
    override var displayState: VoiceTranscriptDisplayState { .noSpeech }
}
