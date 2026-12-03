//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Shows the transcript of a voice recording under its player.
///
/// A long transcript is collapsed to a few lines and expands in place when the header is tapped.
/// Past the expanded limit, the full transcript opens in a sheet.
public struct VoiceRecordingTranscriptView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    let transcript: VoiceTranscript
    let isSentByCurrentUser: Bool
    let collapsedLineLimit: Int
    let expandedLineLimit: Int

    @State private var isExpanded = false
    @State private var isFullTranscriptShown = false
    @State private var textHeights = TranscriptTextHeights()

    public init(
        transcript: VoiceTranscript,
        isSentByCurrentUser: Bool,
        collapsedLineLimit: Int = 3,
        expandedLineLimit: Int = 12
    ) {
        self.transcript = transcript
        self.isSentByCurrentUser = isSentByCurrentUser
        self.collapsedLineLimit = collapsedLineLimit
        self.expandedLineLimit = expandedLineLimit
    }

    init(
        transcript: VoiceTranscript,
        isSentByCurrentUser: Bool,
        isExpanded: Bool
    ) {
        self.init(transcript: transcript, isSentByCurrentUser: isSentByCurrentUser)
        _isExpanded = State(initialValue: isExpanded)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: tokens.spacingXxs) {
            header
            if let text = transcriptText {
                transcriptTextView(text)
                if isExpanded && textHeights.exceedsExpanded {
                    viewFullTranscriptButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(isPresented: $isFullTranscriptShown) {
            if let text = transcriptText {
                VoiceRecordingFullTranscriptView(text: text)
            }
        }
    }

    // MARK: - Header

    @ViewBuilder
    private var header: some View {
        if isCollapsible {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                headerContent
            }
            .buttonStyle(.plain)
            .accessibilityValue(
                Text(
                    isExpanded
                        ? L10n.Message.VoiceRecording.Transcript.Accessibility.expanded
                        : L10n.Message.VoiceRecording.Transcript.Accessibility.collapsed
                )
            )
        } else {
            headerContent
                .accessibilityElement(children: .combine)
        }
    }

    private var headerContent: some View {
        HStack(spacing: tokens.spacingXxs) {
            Image(uiImage: images.voiceTranscript)
                .renderingMode(.template)
                .foregroundColor(headerIconColor)
                .accessibilityHidden(true)
            headerTitleView
            if isCollapsible {
                Image(uiImage: images.voiceTranscriptExpand)
                    .renderingMode(.template)
                    .foregroundColor(headerColor)
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var headerTitleView: some View {
        if isTranscribing {
            Text(headerTitle)
                .font(fonts.footnoteBold)
                .foregroundColor(textColor)
                .shimmering()
        } else {
            Text(headerTitle)
                .font(isStatusOnly ? fonts.footnote : fonts.footnoteBold)
                .foregroundColor(headerColor)
        }
    }

    // MARK: - Text

    private func transcriptTextView(_ text: String) -> some View {
        Text(text)
            .font(fonts.footnote)
            .foregroundColor(textColor)
            .lineLimit(isExpanded ? expandedLineLimit : collapsedLineLimit)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(textMeasurements(text))
            .onPreferenceChange(TranscriptTextHeightsKey.self) { heights in
                textHeights = heights
            }
    }

    /// Hidden copies of the text that tell whether it fits the collapsed and expanded line limits.
    private func textMeasurements(_ text: String) -> some View {
        ZStack(alignment: .topLeading) {
            measuredText(text, lineLimit: collapsedLineLimit, keyPath: \.collapsed)
            measuredText(text, lineLimit: expandedLineLimit, keyPath: \.expanded)
            measuredText(text, lineLimit: nil, keyPath: \.full)
        }
        .hidden()
        .accessibilityHidden(true)
    }

    private func measuredText(
        _ text: String,
        lineLimit: Int?,
        keyPath: WritableKeyPath<TranscriptTextHeights, CGFloat>
    ) -> some View {
        Text(text)
            .font(fonts.footnote)
            .lineLimit(lineLimit)
            .fixedSize(horizontal: false, vertical: true)
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: TranscriptTextHeightsKey.self,
                        value: TranscriptTextHeights().setting(keyPath, to: proxy.size.height)
                    )
                }
            )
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
        guard transcript.status != .pending, transcript.status != .failed else { return nil }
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
        transcript.status == .pending
    }

    private var isCollapsible: Bool {
        transcriptText != nil && textHeights.exceedsCollapsed
    }

    private var headerTitle: String {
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

struct TranscriptTextHeights: Equatable {
    var collapsed: CGFloat = 0
    var expanded: CGFloat = 0
    var full: CGFloat = 0

    var exceedsCollapsed: Bool { full > collapsed + 1 }
    var exceedsExpanded: Bool { full > expanded + 1 }

    func setting(_ keyPath: WritableKeyPath<Self, CGFloat>, to value: CGFloat) -> Self {
        var copy = self
        copy[keyPath: keyPath] = value
        return copy
    }
}

struct TranscriptTextHeightsKey: PreferenceKey {
    static let defaultValue = TranscriptTextHeights()

    static func reduce(value: inout TranscriptTextHeights, nextValue: () -> TranscriptTextHeights) {
        let next = nextValue()
        value.collapsed = max(value.collapsed, next.collapsed)
        value.expanded = max(value.expanded, next.expanded)
        value.full = max(value.full, next.full)
    }
}
