//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// A floating snack bar that displays a transient message.
///
/// The snack bar automatically triggers `onDismiss` after `duration` seconds, or after at least 5 seconds while
/// VoiceOver is running. Tapping the action also triggers it.
///
/// Without a `duration`, it stays 5 seconds, or 8 seconds when it has an action, which gives time to read it and reach the button.
/// With an infinite `duration`, it stays until it is dismissed by its action or by its presenter, such as one with a spinner
/// shown while something is in progress.
public struct SnackBarView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    public let text: String
    /// The icon shown in front of the text, such as `images.snackBarError` for an error. There is no icon when `nil`.
    public let icon: UIImage?
    /// A Boolean value indicating whether a spinner is shown in front of the text, for something still in progress.
    /// It replaces the icon.
    public let showsSpinner: Bool
    public let duration: TimeInterval
    public var onDismiss: (() -> Void)?
    /// The action button at the end of the snack bar. There is no button when `nil`.
    public let action: SnackBarAction?

    public init(
        text: String,
        icon: UIImage? = nil,
        showsSpinner: Bool = false,
        duration: TimeInterval? = nil,
        onDismiss: (() -> Void)? = nil,
        action: SnackBarAction? = nil
    ) {
        self.text = text
        self.icon = icon
        self.showsSpinner = showsSpinner
        self.duration = duration ?? (action == nil ? 5 : 8)
        self.onDismiss = onDismiss
        self.action = action
    }

    public var body: some View {
        HStack(spacing: tokens.spacingXs) {
            Group {
                if showsSpinner {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Color(colors.textOnInverse)))
                } else if let icon {
                    Image(uiImage: icon)
                        .customizable()
                }
            }
            .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
            .padding(.leading, -tokens.spacingXxs)
            .accessibilityHidden(true)
            Text(text)
                .font(fonts.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, tokens.spacingSm)
            if let action {
                Button {
                    action.action()
                    onDismiss?()
                } label: {
                    Text(action.title)
                        .font(fonts.bodyBold)
                        .fixedSize()
                        .padding(.horizontal, tokens.buttonPaddingXWithLabelSm)
                        .frame(minHeight: tokens.buttonVisualHeightSm)
                        .overlay(Capsule().strokeBorder(Color(colors.borderCoreOnInverse), lineWidth: 1))
                        .frame(minHeight: tokens.buttonHitTargetMinHeight)
                        .contentShape(Rectangle())
                }
                .padding(.leading, tokens.spacingXxs)
                .padding(.trailing, -tokens.spacingXs)
            }
        }
        .frame(minHeight: tokens.buttonHitTargetMinHeight)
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
        .compatibility.task(id: text) { @MainActor in
            guard duration.isFinite else { return }
            // Reading the text and reaching the action with VoiceOver takes longer than a glance and a tap.
            let visibleDuration = UIAccessibility.isVoiceOverRunning ? max(duration, 5) : duration
            try? await Task.sleep(nanoseconds: UInt64(visibleDuration * 1_000_000_000))
            // The task is cancelled when the snack bar is dismissed earlier, such as by its action.
            guard !Task.isCancelled else { return }
            onDismiss?()
        }
        .transition(.offset(y: 8).combined(with: .opacity))
        .accessibilityElement(children: action == nil ? .combine : .contain)
        .accessibilityLabel(text)
    }
}

/// A button shown at the end of a snack bar.
public struct SnackBarAction {
    /// The title of the button.
    public let title: String
    /// Called when the button is tapped, before the snack bar is dismissed.
    public let action: @MainActor () -> Void

    /// Creates a snack bar action with a title and the closure called when it is tapped.
    public init(title: String, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.action = action
    }
}

// MARK: - View Modifier

extension View {
    /// Presents a floating snack bar above this view.
    ///
    /// The snack bar auto-dismisses after `duration` seconds.
    /// Without a `duration`, it stays 5 seconds, or 8 seconds when it has an action. With an infinite one, it stays until `text` is `nil`.
    /// - Parameters:
    ///   - text: A binding to the text. Set to a non-nil value to show;
    ///     the modifier resets it to `nil` when the snack bar dismisses.
    ///   - icon: The icon shown in front of the text. There is no icon when `nil`.
    ///   - showsSpinner: Whether a spinner is shown in front of the text. It replaces the icon.
    ///   - duration: How long the snack bar stays visible. While VoiceOver is running, it stays at least 5 seconds.
    ///   - action: The action button at the end of the snack bar. There is no button when `nil`.
    ///   - bottomOffset: Extra offset from the bottom of this view.
    public func snackBar(
        text: Binding<String?>,
        icon: UIImage? = nil,
        showsSpinner: Bool = false,
        duration: TimeInterval? = nil,
        action: SnackBarAction? = nil,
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
