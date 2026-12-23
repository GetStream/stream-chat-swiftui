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

@available(iOS 16.0, *)
struct FittingSheetDetentConfiguration: Equatable {
    let detents: Set<PresentationDetent>
    let initialDetent: PresentationDetent

    static func resolve(
        fittedHeight: CGFloat,
        mediumHeight: CGFloat
    ) -> FittingSheetDetentConfiguration {
        guard fittedHeight > 0, mediumHeight > 0 else {
            return .init(detents: [.medium, .large], initialDetent: .medium)
        }

        let largeHeight = mediumHeight * 2
        if fittedHeight >= largeHeight {
            return .init(detents: [.medium, .large], initialDetent: .large)
        }

        let fittedDetent = PresentationDetent.height(fittedHeight)
        if fittedHeight >= mediumHeight {
            return .init(detents: [fittedDetent, .large], initialDetent: fittedDetent)
        }

        return .init(detents: [fittedDetent, .medium], initialDetent: fittedDetent)
    }
}

struct FittingSheetDetentModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.modifier(FittingSheetDetentModifieriOS16())
        } else {
            content
        }
    }
}

@available(iOS 16.0, *)
private struct FittingSheetDetentModifieriOS16: ViewModifier {
    @State private var contentHeight: CGFloat = 0
    @State private var topInset: CGFloat = 0
    @State private var mediumHeight: CGFloat = 0
    @State private var selectedDetent: PresentationDetent = .medium
    @State private var isAtInitialDetent = true

    private var configuration: FittingSheetDetentConfiguration {
        .resolve(
            fittedHeight: contentHeight > 0 ? topInset + contentHeight : 0,
            mediumHeight: mediumHeight
        )
    }

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(SheetContentHeightPreferenceKey.self) { height in
                guard height > 0 else { return }
                updateMeasuredLayout {
                    contentHeight = height
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                guard mediumHeight == 0, height > 0 else { return }
                updateMeasuredLayout {
                    mediumHeight = height
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { inset in
                updateMeasuredLayout {
                    topInset = inset
                }
            }
            .onChange(of: selectedDetent) { newDetent in
                guard contentHeight > 0, mediumHeight > 0 else { return }
                isAtInitialDetent = newDetent == configuration.initialDetent
            }
            .presentationDetents(configuration.detents, selection: $selectedDetent)
    }

    private func updateMeasuredLayout(_ updates: () -> Void) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            updates()
            if contentHeight > 0, mediumHeight > 0, isAtInitialDetent {
                selectedDetent = configuration.initialDetent
            }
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
