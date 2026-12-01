//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// A floating snack bar that displays a transient message.
///
/// The snack bar automatically triggers `onDismiss` after `duration` seconds, 2 seconds later when it has an action,
/// or after at least 10 seconds when it has an action and VoiceOver is running. Tapping the action also triggers it.
public struct SnackBarView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    public let text: String
    /// The icon shown in front of the text, such as `images.snackBarError` for an error. There is no icon when `nil`.
    public let icon: UIImage?
    /// A Boolean value indicating whether a spinner is shown in front of the text, for something still in progress.
    public let showsSpinner: Bool
    public let duration: TimeInterval
    public var onDismiss: (() -> Void)?
    /// The action button at the end of the snack bar. There is no button when `nil`.
    public let action: Action?

    public init(
        text: String,
        icon: UIImage? = nil,
        showsSpinner: Bool = false,
        duration: TimeInterval = 5,
        onDismiss: (() -> Void)? = nil,
        action: Action? = nil
    ) {
        self.text = text
        self.icon = icon
        self.showsSpinner = showsSpinner
        self.duration = duration
        self.onDismiss = onDismiss
        self.action = action
    }

    public var body: some View {
        HStack(spacing: tokens.spacingXs) {
            if showsSpinner {
                LoadingView()
                    .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                    .padding(.leading, -tokens.spacingXxs)
                    .accessibilityHidden(true)
            }
            if let icon {
                Image(uiImage: icon)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                    .padding(.leading, -tokens.spacingXxs)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(fonts.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, tokens.spacingSm)
            if let action {
                Button {
                    action()
                    onDismiss?()
                } label: {
                    Text(action.title)
                        .font(fonts.bodyBold)
                        .padding(.horizontal, tokens.spacingMd)
                        .frame(minHeight: 32)
                        .overlay(Capsule().strokeBorder(Color(colors.borderCoreOnInverse), lineWidth: 1))
                        .frame(minHeight: tokens.buttonHitTargetMinHeight)
                        .contentShape(Rectangle())
                }
                .padding(.leading, tokens.spacingXxs)
                .padding(.trailing, -tokens.spacingXs)
            }
        }
        .padding(.horizontal, tokens.spacingMd)
        .foregroundColor(Color(colors.textOnInverse))
        .background(Color(colors.backgroundCoreInverse))
        .clipShape(Capsule())
        .shadow(
            color: Color(tokens.lightElevation3.color),
            radius: tokens.lightElevation3.blur / 2,
            x: tokens.lightElevation3.x,
            y: tokens.lightElevation3.y
        )
        .onAppear {
            let visibleDuration: TimeInterval
            if action == nil {
                visibleDuration = duration
            } else {
                // Reaching the action with VoiceOver takes longer than tapping it.
                visibleDuration = UIAccessibility.isVoiceOverRunning ? max(duration + 2, 10) : duration + 2
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + visibleDuration) {
                onDismiss?()
            }
        }
        .transition(.offset(y: 8).combined(with: .opacity))
        .accessibilityElement(children: action == nil ? .combine : .contain)
        .accessibilityLabel(text)
    }
}

extension SnackBarView {
    /// A button shown at the end of a snack bar.
    public struct Action {
        /// The title of the button.
        public let title: String
        /// Called when the button is tapped, before the snack bar is dismissed.
        public let action: @MainActor () -> Void

        /// Creates a snack bar action with a title and the closure called when it is tapped.
        public init(title: String, action: @escaping @MainActor () -> Void) {
            self.title = title
            self.action = action
        }

        /// Calls the action.
        @MainActor
        public func callAsFunction() {
            action()
        }
    }

    /// The spinning `Icon/loading` glyph of the `Core / iOS / Snackbar` component.
    private struct LoadingView: View {
        @Injected(\.colors) private var colors
        @Injected(\.tokens) private var tokens

        @State private var isAnimating = false

        var body: some View {
            ZStack {
                Circle()
                    .stroke(Color(colors.textOnInverse).opacity(0.35), lineWidth: tokens.iconStrokeEmphasis)
                Circle()
                    .trim(from: 0, to: 0.215)
                    .stroke(
                        Color(colors.textOnInverse),
                        style: StrokeStyle(lineWidth: tokens.iconStrokeEmphasis, lineCap: .round)
                    )
                    .rotationEffect(.degrees(isAnimating ? 360 : 0))
                    .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isAnimating)
            }
            .frame(width: 15, height: 15)
            .onAppear { isAnimating = true }
        }
    }
}

// MARK: - View Modifier

extension View {
    /// Presents a floating snack bar above this view.
    ///
    /// The snack bar auto-dismisses after `duration` seconds, 2 seconds later when it has an action.
    /// - Parameters:
    ///   - text: A binding to the text. Set to a non-nil value to show;
    ///     the modifier resets it to `nil` when the snack bar dismisses.
    ///   - icon: The icon shown in front of the text. There is no icon when `nil`.
    ///   - showsSpinner: Whether a spinner is shown in front of the text.
    ///   - duration: How long the snack bar stays visible. With an action, it stays 2 seconds longer, and with
    ///     VoiceOver running at least 10 seconds.
    ///   - action: The action button at the end of the snack bar. There is no button when `nil`.
    ///   - bottomOffset: Extra offset from the bottom of this view.
    public func snackBar(
        text: Binding<String?>,
        icon: UIImage? = nil,
        showsSpinner: Bool = false,
        duration: TimeInterval = 5,
        action: SnackBarView.Action? = nil,
        bottomOffset: CGFloat = 0
    ) -> some View {
        overlay(
            Group {
                if let value = text.wrappedValue {
                    SnackBarView(
                        text: value,
                        icon: icon,
                        showsSpinner: showsSpinner,
                        duration: duration,
                        onDismiss: {
                            // A text set since this one appeared stays, such as one that the action shows.
                            guard text.wrappedValue == value else { return }
                            withAnimation {
                                text.wrappedValue = nil
                            }
                        },
                        action: action
                    )
                    .id(value)
                }
            }
            .animation(.easeInOut, value: text.wrappedValue)
            .offset(y: -bottomOffset),
            alignment: .bottom
        )
    }
}
