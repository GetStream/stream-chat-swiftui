//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Shows the transcript of a voice recording under its player.
///
/// Without a transcript, it shows a link that requests one.
/// A transcript longer than ``VoiceTranscriptOptions/characterLimit`` is cut at the last whole word
/// within the limit, and the full transcript opens in a sheet.
/// The detected languages are listed under the text when ``VoiceTranscriptOptions/showLanguages`` is enabled.
public struct VoiceRecordingTranscriptView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens
    @Injected(\.utils) private var utils

    let transcript: VoiceTranscript?
    let isSentByCurrentUser: Bool
    let onTranscribe: @MainActor () -> Void

    @State private var isFullTranscriptShown = false

    public init(
        transcript: VoiceTranscript?,
        isSentByCurrentUser: Bool,
        onTranscribe: @escaping @MainActor () -> Void = {}
    ) {
        self.transcript = transcript
        self.isSentByCurrentUser = isSentByCurrentUser
        self.onTranscribe = onTranscribe
    }

    public var body: some View {
        content(for: VoiceTranscriptDisplayState(transcript: transcript))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(tokens.spacingXxs)
    }

    @ViewBuilder
    private func content(for state: VoiceTranscriptDisplayState) -> some View {
        switch state {
        case .transcribe:
            transcribeButton
        case .transcribing:
            header(
                title: L10n.Message.VoiceRecording.Transcript.transcribing,
                font: fonts.footnoteBold,
                color: textColor,
                iconColor: Color(colors.textSecondary),
                shimmers: true
            )
        case .unavailable:
            statusHeader(title: L10n.Message.VoiceRecording.Transcript.unavailable)
        case .noSpeech:
            statusHeader(title: L10n.Message.VoiceRecording.Transcript.noSpeech)
        case let .text(text):
            let options = utils.messageListConfig.voiceTranscriptOptions
            let shownText = VoiceTranscriptText(text, characterLimit: options.characterLimit)
            let languages = options.showLanguages ? transcript?.languagesDescription() : nil
            VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                header(
                    title: L10n.Message.VoiceRecording.Transcript.title,
                    font: fonts.footnoteBold,
                    color: textColor,
                    iconColor: textColor
                )
                Text(shownText.text)
                    .font(fonts.footnote)
                    .foregroundColor(textColor)
                    .fixedSize(horizontal: false, vertical: true)
                if let languages {
                    Text(languages)
                        .font(fonts.footnote)
                        .foregroundColor(Color(colors.textTertiary))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if shownText.isTruncated {
                    viewFullTranscriptButton(text: text)
                }
            }
        }
    }

    // MARK: - Transcribe

    private var transcribeButton: some View {
        Button(action: onTranscribe) {
            HStack(spacing: tokens.spacingXxs) {
                Image(uiImage: images.voiceTranscript)
                    .renderingMode(.template)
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

    private func statusHeader(title: String) -> some View {
        header(
            title: title,
            font: fonts.footnote,
            color: Color(colors.textTertiary),
            iconColor: Color(colors.textTertiary)
        )
    }

    private func header(
        title: String,
        font: Font,
        color: Color,
        iconColor: Color,
        shimmers: Bool = false
    ) -> some View {
        HStack(spacing: tokens.spacingXxs) {
            Image(uiImage: images.voiceTranscript)
                .renderingMode(.template)
                .foregroundColor(iconColor)
                .accessibilityHidden(true)
            if shimmers {
                Text(title)
                    .font(font)
                    .foregroundColor(color)
                    .shimmering()
            } else {
                Text(title)
                    .font(font)
                    .foregroundColor(color)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func viewFullTranscriptButton(text: String) -> some View {
        Button {
            isFullTranscriptShown = true
        } label: {
            Text(L10n.Message.VoiceRecording.Transcript.viewFull)
                .font(fonts.footnote)
                .foregroundColor(Color(colors.chatTextLink))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isFullTranscriptShown) {
            VoiceRecordingFullTranscriptView(text: text)
        }
    }

    private var textColor: Color {
        Color(isSentByCurrentUser ? colors.chatTextOutgoing : colors.chatTextIncoming)
    }
}

/// What the transcript view shows for a transcript.
enum VoiceTranscriptDisplayState: Equatable {
    /// There is no transcript, so one can be requested.
    case transcribe
    case transcribing
    case unavailable
    case noSpeech
    /// The transcribed text, without leading and trailing whitespace.
    case text(String)

    init(transcript: VoiceTranscript?) {
        guard let transcript else {
            self = .transcribe
            return
        }
        switch transcript.status {
        case .pending:
            self = .transcribing
        case .failed:
            self = .unavailable
        case .completed where transcript.hasNoSpeech:
            self = .noSpeech
        default:
            if let text = transcript.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                self = .text(text)
            } else {
                self = .unavailable
            }
        }
    }
}

extension VoiceTranscript {
    func languagesDescription(locale: Locale = .current) -> String? {
        var names: [String] = []
        for language in languages {
            let code = language.code.trimmingCharacters(in: .whitespaces)
            guard !code.isEmpty else { continue }
            let name = locale.localizedString(forLanguageCode: code) ?? code
            if !names.contains(name) {
                names.append(name)
            }
        }
        guard !names.isEmpty else { return nil }
        return L10n.Message.VoiceRecording.Transcript.languages(names.joined(separator: ", "))
    }
}

/// A transcript cut at the last whole word within a character limit.
struct VoiceTranscriptText {
    let text: String
    let isTruncated: Bool

    init(_ text: String, characterLimit: Int) {
        guard
            let cutIndex = text.index(text.startIndex, offsetBy: max(0, characterLimit), limitedBy: text.endIndex),
            cutIndex < text.endIndex
        else {
            self.text = text
            isTruncated = false
            return
        }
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
        VStack(spacing: 0) {
            Text(L10n.Message.VoiceRecording.Transcript.title)
                .font(fonts.headline)
                .foregroundColor(Color(colors.textPrimary))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, tokens.spacingSm + tokens.spacingXxxs)
                .padding(tokens.spacingSm)
                .accessibilityAddTraits(.isHeader)
            ScrollView {
                Text(text)
                    .font(fonts.body)
                    .foregroundColor(Color(colors.textPrimary))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, tokens.spacingMd)
                    .padding(.bottom, tokens.spacingMd)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(colors.backgroundCoreElevation1).edgesIgnoringSafeArea(.all))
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
