//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Shows the transcript of a voice recording under its player.
///
/// Without a transcript, it shows a link that requests one.
/// A long transcript is cut at the last whole word within the character limit,
/// and the full transcript opens in a sheet.
public struct VoiceRecordingTranscriptView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    let transcript: VoiceTranscript?
    let isSentByCurrentUser: Bool
    let characterLimit: Int
    let onTranscribe: @MainActor () -> Void

    @State private var isFullTranscriptShown = false

    public init(
        transcript: VoiceTranscript?,
        isSentByCurrentUser: Bool,
        characterLimit: Int = 400,
        onTranscribe: @escaping @MainActor () -> Void = {}
    ) {
        self.transcript = transcript
        self.isSentByCurrentUser = isSentByCurrentUser
        self.characterLimit = characterLimit
        self.onTranscribe = onTranscribe
    }

    public var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(tokens.spacingXxs)
            .sheet(isPresented: $isFullTranscriptShown) {
                if let text = transcriptText {
                    VoiceRecordingFullTranscriptView(text: text)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if let transcript {
            VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                header(for: transcript)
                if let text = transcriptText {
                    let shownText = VoiceTranscriptText(text, characterLimit: characterLimit)
                    Text(shownText.text)
                        .font(fonts.footnote)
                        .foregroundColor(textColor)
                        .fixedSize(horizontal: false, vertical: true)
                    if shownText.isTruncated {
                        viewFullTranscriptButton
                    }
                }
            }
        } else {
            transcribeButton
        }
    }

    // MARK: - Transcribe

    private var transcribeButton: some View {
        Button(action: onTranscribe) {
            HStack(spacing: tokens.spacingXxs) {
                Image(uiImage: images.voiceTranscript)
                    .resizable()
                    .renderingMode(.template)
                    .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                    .accessibilityHidden(true)
                Text(L10n.Message.VoiceRecording.Transcript.transcribe)
                    .font(fonts.footnoteBold)
            }
            .foregroundColor(Color(colors.chatTextLink))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Header

    private func header(for transcript: VoiceTranscript) -> some View {
        HStack(spacing: tokens.spacingXxs) {
            Image(uiImage: images.voiceTranscript)
                .renderingMode(.template)
                .foregroundColor(headerIconColor)
                .accessibilityHidden(true)
            headerTitleView(for: transcript)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func headerTitleView(for transcript: VoiceTranscript) -> some View {
        if isTranscribing {
            Text(headerTitle(for: transcript))
                .font(fonts.footnoteBold)
                .foregroundColor(textColor)
                .shimmering()
        } else {
            Text(headerTitle(for: transcript))
                .font(isStatusOnly ? fonts.footnote : fonts.footnoteBold)
                .foregroundColor(headerColor)
        }
    }

    private var viewFullTranscriptButton: some View {
        Button {
            isFullTranscriptShown = true
        } label: {
            Text(L10n.Message.VoiceRecording.Transcript.viewFull)
                .font(fonts.footnote)
                .foregroundColor(Color(colors.chatTextLink))
        }
        .buttonStyle(.plain)
    }

    // MARK: - State

    /// The text shown under the header, `nil` while there is nothing to read.
    private var transcriptText: String? {
        guard let transcript, transcript.status != .pending, transcript.status != .failed else { return nil }
        guard let text = transcript.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            return nil
        }
        return text
    }

    /// Whether the header shows a status instead of introducing the text.
    private var isStatusOnly: Bool {
        transcriptText == nil
    }

    private var isTranscribing: Bool {
        transcript?.status == .pending
    }

    private func headerTitle(for transcript: VoiceTranscript) -> String {
        switch transcript.status {
        case .pending:
            return L10n.Message.VoiceRecording.Transcript.transcribing
        case .failed:
            return L10n.Message.VoiceRecording.Transcript.unavailable
        default:
            return transcriptText == nil
                ? L10n.Message.VoiceRecording.Transcript.noSpeech
                : L10n.Message.VoiceRecording.Transcript.title
        }
    }

    private var textColor: Color {
        Color(isSentByCurrentUser ? colors.chatTextOutgoing : colors.chatTextIncoming)
    }

    private var headerColor: Color {
        isStatusOnly ? Color(colors.textTertiary) : textColor
    }

    private var headerIconColor: Color {
        isTranscribing ? Color(colors.textSecondary) : headerColor
    }
}

/// A transcript cut at the last whole word within a character limit.
struct VoiceTranscriptText {
    let text: String
    let isTruncated: Bool

    init(_ text: String, characterLimit: Int) {
        guard text.count > characterLimit else {
            self.text = text
            isTruncated = false
            return
        }
        let cutIndex = text.index(text.startIndex, offsetBy: characterLimit)
        var kept = text[..<cutIndex]
        if !text[cutIndex].isWhitespace, let lastWhitespace = kept.lastIndex(where: \.isWhitespace) {
            kept = kept[..<lastWhitespace]
        }
        self.text = kept.trimmingCharacters(in: .whitespacesAndNewlines) + "…"
        isTruncated = true
    }
}

/// The full transcript of a voice recording, shown in a sheet.
struct VoiceRecordingFullTranscriptView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    let text: String

    var body: some View {
        VStack(spacing: tokens.spacingMd) {
            Text(L10n.Message.VoiceRecording.Transcript.title)
                .font(fonts.headlineBold)
                .foregroundColor(Color(colors.textPrimary))
                .accessibilityAddTraits(.isHeader)
            ScrollView {
                Text(text)
                    .font(fonts.body)
                    .foregroundColor(Color(colors.textPrimary))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.top, tokens.spacingLg)
        .padding(.horizontal, tokens.spacingMd)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(colors.backgroundCoreElevation1).edgesIgnoringSafeArea(.bottom))
        .modifier(PresentationDetentsModifier(sheetSizes: [.medium, .large]))
        .modifier(PresentationDragIndicatorModifier())
    }
}

private struct PresentationDragIndicatorModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.presentationDragIndicator(.visible)
        } else {
            content
        }
    }
}
