//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// The button for sending messages.
public struct SendMessageButton: View {
    @Environment(\.layoutDirection) private var layoutDirection

    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    var enabled: Bool
    var onTap: () -> Void
    var onLongPress: (() -> Void)?

    /// Creates the send message button.
    /// - Parameters:
    ///   - enabled: Whether the button can be tapped.
    ///   - onTap: Called when the button is tapped.
    ///   - onLongPress: Called when the button is long pressed. When `nil`, the button has no long press.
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
        LongPressButton(
            action: onTap,
            longPressAction: onLongPress,
            longPressActionName: L10n.Composer.ScheduleMessage.title
        ) {
            Image(uiImage: images.composerSend)
                .renderingMode(.template)
                .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                .scaleEffect(x: layoutDirection == .rightToLeft ? -1 : 1, y: 1)
        }
        .buttonStyle(StreamButtonStyle(role: .primary, style: .solid, size: .small, isIconOnly: true))
        .disabled(!enabled)
        .accessibilityLabel(Text(L10n.Composer.Placeholder.message))
        .accessibilityIdentifier("SendMessageButton")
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
