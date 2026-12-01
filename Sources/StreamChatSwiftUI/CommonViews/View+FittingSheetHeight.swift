//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

extension View {
    /// Makes a sheet as tall as this view, from the `Core / iOS / Sheet` component.
    ///
    /// The view scrolls when it is taller than the screen, under a navigation bar that stays in place. The sheet gets
    /// the sheet background and the grabber.
    /// - Parameter estimated: The height of this view until it is measured, so the sheet doesn't open at a different
    ///   height first.
    func fittingSheetHeight(estimated: CGFloat) -> some View {
        modifier(FittingSheetHeightModifier(estimatedHeight: estimated))
    }
}

private struct FittingSheetHeightModifier: ViewModifier {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens

    @State private var contentHeight: CGFloat?
    @State private var topInset: CGFloat = 0

    let estimatedHeight: CGFloat

    func body(content: Content) -> some View {
        ScrollView {
            content
                .padding(.bottom, tokens.spacingMd)
                .background(
                    GeometryReader { proxy in
                        Color.clear
                            .onAppear { contentHeight = proxy.size.height }
                            .onChange(of: proxy.size.height) { contentHeight = $0 }
                    }
                )
        }
        // The scroll view reaches under a navigation bar, which shows up as its top safe area inset.
        .background(
            GeometryReader { proxy in
                Color.clear
                    .onAppear { topInset = proxy.safeAreaInsets.top }
                    .onChange(of: proxy.safeAreaInsets.top) { topInset = $0 }
            }
        )
        .background(Color(colors.backgroundCoreElevation1).edgesIgnoringSafeArea(.all))
        .modifier(PresentationDetentsModifier(sheetSizes: [.custom(sheetHeight)]))
        .compatibility.presentationDragIndicatorVisible()
    }

    private var sheetHeight: CGFloat {
        topInset + (contentHeight ?? estimatedHeight + tokens.spacingMd)
    }
}
