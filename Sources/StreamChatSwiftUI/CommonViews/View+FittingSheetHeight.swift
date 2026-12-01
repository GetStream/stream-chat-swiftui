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
        Group {
            if #available(iOS 16.0, *) {
                ScrollView {
                    content
                        .padding(.bottom, tokens.spacingMd)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                }
                // The navigation bar is outside the measured content and contributes to the scroll view's top inset.
                .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
                .presentationDetents([.height(sheetHeight)])
                .presentationDragIndicator(.visible)
            } else {
                ScrollView {
                    content.padding(.bottom, tokens.spacingMd)
                }
            }
        }
        .background(Color(colors.backgroundCoreElevation1).edgesIgnoringSafeArea(.all))
    }

    private var sheetHeight: CGFloat {
        topInset + (contentHeight ?? estimatedHeight + tokens.spacingMd)
    }
}
