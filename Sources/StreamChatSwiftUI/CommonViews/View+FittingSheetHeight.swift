//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

extension View {
    /// Makes a sheet as tall as this view, from the `Core / iOS / Sheet` component.
    ///
    /// The view scrolls when it is taller than the screen, under a navigation bar that stays in place. The sheet gets
    /// the sheet background.
    func fittingSheetHeight() -> some View {
        modifier(FittingSheetHeightModifier())
    }

    func reportSheetContentHeight() -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(key: SheetContentHeightPreferenceKey.self, value: proxy.size.height)
            }
        )
    }
}

private struct SheetContentHeightPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct FittingSheetDetentModifier: ViewModifier {
    @State private var contentHeight: CGFloat = 0
    @State private var topInset: CGFloat = 0

    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content
                .onPreferenceChange(SheetContentHeightPreferenceKey.self) { contentHeight = $0 }
                .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
                .presentationDetents([.height(topInset + contentHeight)])
        } else {
            content
        }
    }
}

private struct FittingSheetHeightModifier: ViewModifier {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens

    @State private var contentHeight: CGFloat = 0
    @State private var topInset: CGFloat = 0

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 16.0, *) {
                ScrollView {
                    content
                        .padding(.bottom, tokens.spacingMd)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                }
                .compatibility.scrollBounceBehaviorBasedOnSize()
                // The navigation bar is outside the measured content and contributes to the scroll view's top inset.
                .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
                .presentationDetents([.height(topInset + contentHeight)])
            } else {
                ScrollView {
                    content.padding(.bottom, tokens.spacingMd)
                }
            }
        }
        .background(
            Color(colors.backgroundCoreElevation1)
                // While the sheet slides in, it is taller than this view by up to the bottom safe area it adds when it lands.
                .padding(.bottom, -content.bottomSafeArea)
                .edgesIgnoringSafeArea(.all)
        )
    }
}
