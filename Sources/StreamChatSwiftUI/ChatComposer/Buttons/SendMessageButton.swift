//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// The button for sending messages.
public struct SendMessageButton: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var layoutDirection

    @State private var skipsNextTap = false
    @GestureState private var isPressing = false

    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    var enabled: Bool
    var onTap: () -> Void
    var onLongPress: (() -> Void)?

    /// Creates the send message button.
    /// - Parameter onLongPress: Called when the button is long pressed. When `nil`, the button has no long press.
    public init(
        enabled: Bool,
        onTap: @escaping () -> Void,
        onLongPress: (() -> Void)? = nil
    ) {
        self.enabled = enabled
        self.onTap = onTap
        self.onLongPress = onLongPress
    }

    public var body: some View {
        Button {
            // Releasing a long press also fires the button's action. That tap is skipped.
            if skipsNextTap {
                skipsNextTap = false
            } else {
                onTap()
            }
        } label: {
            Image(uiImage: images.composerSend)
                .renderingMode(.template)
                .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                .scaleEffect(x: layoutDirection == .rightToLeft ? -1 : 1, y: 1)
        }
        .simultaneousGesture(longPressGesture, including: longPressAction != nil ? .all : .subviews)
        .onChange(of: isPressing) { isPressing in
            // A release that never reaches the button, such as a cancelled touch, must not skip the next tap.
            if isPressing {
                skipsNextTap = false
            }
        }
        // Assistive activation doesn't go through the touch handling above.
        .accessibilityAction { onTap() }
        .modifier(LongPressAccessibilityAction(name: L10n.Composer.ScheduleMessage.title, action: longPressAction))
        .buttonStyle(StreamButtonStyle(role: .primary, style: .solid, size: .small, isIconOnly: true))
        .disabled(!enabled)
        .accessibilityLabel(Text(L10n.Composer.Placeholder.message))
        .accessibilityIdentifier("SendMessageButton")
    }

    private var longPressAction: (() -> Void)? {
        enabled && isEnabled ? onLongPress : nil
    }

    private var longPressGesture: some Gesture {
        LongPressGesture()
            .updating($isPressing) { value, state, _ in
                state = value
            }
            .onEnded { _ in
                skipsNextTap = true
                triggerHapticFeedback(style: .medium)
                onLongPress?()
            }
    }
}

// VoiceOver can't long press, so the long press is also a named action.
private struct LongPressAccessibilityAction: ViewModifier {
    let name: String
    let action: (() -> Void)?

    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            // The condition is inside the actions, which keeps the identity of the button.
            content.accessibilityActions {
                if let action {
                    Button(name, action: action)
                }
            }
        } else if let action {
            content.accessibilityAction(named: Text(name), action)
        } else {
            content
        }
    }
}

@available(iOS 15, *)
#Preview {
    HStack(spacing: 16) {
        VStack {
            Section("Light") {
                SendMessageButton(
                    enabled: true,
                    onTap: {}
                )

                SendMessageButton(
                    enabled: false,
                    onTap: {}
                )
            }
        }
        .padding()
        .frame(width: 120)

        VStack {
            Text("Dark")
            SendMessageButton(
                enabled: true,
                onTap: {}
            )

            SendMessageButton(
                enabled: false,
                onTap: {}
            )
        }
        .padding()
        .frame(width: 120)
        .colorScheme(.dark)
        .background(Color.black)
    }
}
