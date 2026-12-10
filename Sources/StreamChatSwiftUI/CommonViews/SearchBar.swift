//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// Search bar used in the message search and in the unified search.
///
/// With `onCancel` the cancel button is always visible and what it does is up to the caller. Without it, the
/// cancel button shows while editing and clears the text.
struct SearchBar: View, KeyboardReadable {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    @Binding var text: String
    private let focusesOnAppear: Bool
    private let onCancel: (@MainActor () -> Void)?
    @State private var isEditing = false
    @State private var isFocused = false

    init(
        text: Binding<String>,
        focusesOnAppear: Bool = false,
        onCancel: (@MainActor () -> Void)? = nil
    ) {
        _text = text
        self.focusesOnAppear = focusesOnAppear
        self.onCancel = onCancel
    }

    var body: some View {
        if let onCancel {
            HStack(spacing: tokens.spacingXxs) {
                searchInput(showsLargeClearButton: true)
                Button(action: onCancel) {
                    Text(L10n.Message.Search.cancel)
                        .font(fonts.bodyBold)
                        .foregroundColor(Color(colors.buttonPrimaryText))
                        .padding(.horizontal, tokens.buttonPaddingXWithLabelMd)
                        .frame(minHeight: tokens.buttonHitTargetMinHeight)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("SearchBarCancelButton")
            }
            .padding(.leading, tokens.spacingMd)
            .padding(.trailing, tokens.spacingXs)
            .padding(.vertical, tokens.spacingXs)
            .frame(minHeight: 72)
        } else {
            HStack {
                searchInput(showsLargeClearButton: false)
                    .transition(.identity)
                    .animation(.easeInOut, value: isEditing)

                if isEditing {
                    Button(action: {
                        isEditing = false
                        text = ""
                        resignFirstResponder()
                    }) {
                        Text(L10n.Message.Search.cancel)
                            .font(fonts.body)
                            .foregroundColor(Color(colors.accentPrimary))
                    }
                    .frame(height: tokens.iconSizeLg)
                    .transition(.move(edge: .trailing))
                    .animation(.easeInOut)
                }
            }
            .padding(.top, tokens.spacingMd)
            .padding(.bottom, tokens.spacingXs)
            .padding(.horizontal, tokens.spacingMd)
            .background(Color(colors.backgroundCoreElevation0))
            .onReceive(keyboardWillChangePublisher) { shown in
                if shown {
                    isEditing = true
                }
                if !shown && isEditing {
                    isEditing = false
                }
            }
            .accessibilityIdentifier("SearchBar")
        }
    }

    private func searchInput(showsLargeClearButton: Bool) -> some View {
        HStack(spacing: tokens.spacingXs) {
            Image(uiImage: images.emptySearch)
                .customizable()
                .foregroundColor(Color(iconColor))
                .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                .accessibilityHidden(isSearchScreenBar)

            textField

            if !text.isEmpty {
                Button(action: {
                    text = ""
                }) {
                    Image(uiImage: images.searchClose)
                        .customizable()
                        .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                        .foregroundColor(Color(iconColor))
                        .frame(
                            width: showsLargeClearButton ? tokens.buttonHitTargetMinWidth : nil,
                            height: showsLargeClearButton ? tokens.buttonHitTargetMinHeight : nil
                        )
                        .contentShape(Rectangle())
                }
                .modifier(SearchBarClearButtonAccessibilityModifier(isEnabled: isSearchScreenBar))
            }
        }
        .padding(.leading, tokens.spacingMd)
        .padding(.trailing, showsLargeClearButton && !text.isEmpty ? 0 : tokens.spacingMd)
        .padding(.vertical, showsLargeClearButton ? 0 : tokens.spacingSm)
        .frame(height: 48)
        .modifier(SearchInputBorderModifier(isCapsule: showsLargeClearButton, isFocused: isFocused))
    }

    @ViewBuilder private var textField: some View {
        if #available(iOS 15.0, *) {
            FocusableSearchTextField(
                text: $text,
                isFocused: $isFocused,
                focusesOnAppear: focusesOnAppear,
                isSearchScreenField: onCancel != nil
            )
        } else {
            TextField(L10n.Message.Search.title, text: $text)
                .font(fonts.body)
                .foregroundColor(Color(colors.inputTextDefault))
                .modifier(SearchBarTextFieldIdentifierModifier(isEnabled: isSearchScreenBar))
        }
    }

    private var isSearchScreenBar: Bool {
        onCancel != nil
    }

    private var iconColor: UIColor {
        isSearchScreenBar && (isFocused || !text.isEmpty) ? colors.inputTextDefault : colors.inputTextIcon
    }
}

// The message search keeps the identifier of its container, which its UI tests rely on.
private struct SearchBarTextFieldIdentifierModifier: ViewModifier {
    let isEnabled: Bool

    func body(content: Content) -> some View {
        if isEnabled {
            content.accessibilityIdentifier("SearchBarTextField")
        } else {
            content
        }
    }
}

private struct SearchBarClearButtonAccessibilityModifier: ViewModifier {
    let isEnabled: Bool

    func body(content: Content) -> some View {
        if isEnabled {
            content
                .accessibilityLabel(Text(L10n.UnifiedSearch.SearchBar.clear))
                .accessibilityIdentifier("SearchBarClearButton")
        } else {
            content
        }
    }
}

private struct SearchInputBorderModifier: ViewModifier {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens

    let isCapsule: Bool
    let isFocused: Bool

    func body(content: Content) -> some View {
        if isCapsule {
            content
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(
                            Color(isFocused ? colors.borderUtilityActive : colors.borderCoreDefault),
                            lineWidth: 1
                        )
                )
        } else {
            content
                .clipShape(RoundedRectangle(cornerRadius: tokens.radiusMax, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: tokens.radiusMax, style: .continuous)
                        .stroke(Color(colors.borderCoreDefault), lineWidth: 1)
                )
        }
    }
}

@available(iOS 15.0, *)
private struct FocusableSearchTextField: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts

    @Binding var text: String
    @Binding var isFocused: Bool
    let focusesOnAppear: Bool
    let isSearchScreenField: Bool

    @FocusState private var isTextFieldFocused: Bool
    @State private var didFocusOnAppear = false
    // The field edits its own copy, since it keeps showing the typed text when the binding rejects a change.
    @State private var fieldText: String
    @State private var lastFieldSync: SearchFieldSync

    init(
        text: Binding<String>,
        isFocused: Binding<Bool>,
        focusesOnAppear: Bool,
        isSearchScreenField: Bool
    ) {
        _text = text
        _isFocused = isFocused
        self.focusesOnAppear = focusesOnAppear
        self.isSearchScreenField = isSearchScreenField
        _fieldText = State(initialValue: text.wrappedValue)
        _lastFieldSync = State(initialValue: SearchFieldSync(text: text.wrappedValue))
    }

    var body: some View {
        TextField(
            "",
            text: $fieldText,
            prompt: Text(L10n.Message.Search.title)
                .foregroundColor(Color(colors.inputTextPlaceholder))
        )
        .font(fonts.body)
        .foregroundColor(Color(colors.inputTextDefault))
        .submitLabel(isSearchScreenField ? .search : .return)
        .disableAutocorrection(isSearchScreenField ? true : nil)
        .textInputAutocapitalization(isSearchScreenField ? .never : nil)
        .focused($isTextFieldFocused)
        .onChange(of: isTextFieldFocused) { newValue in
            guard isSearchScreenField else { return }
            isFocused = newValue
        }
        .onChange(of: fieldText) { newValue in
            if text != newValue {
                text = newValue
            }
            lastFieldSync.text = text
            if text != newValue {
                fieldText = text
            }
        }
        .onChange(of: text) { _ in
            // Changes coming from the field are skipped, since they can arrive after newer typing.
            guard text != lastFieldSync.text else { return }
            lastFieldSync.text = text
            fieldText = text
        }
        .onAppear {
            if fieldText != text {
                lastFieldSync.text = text
                fieldText = text
            }
            guard focusesOnAppear, !didFocusOnAppear else { return }
            didFocusOnAppear = true
            DispatchQueue.main.async {
                isTextFieldFocused = true
            }
        }
        .modifier(SearchBarTextFieldIdentifierModifier(isEnabled: isSearchScreenField))
    }
}

@MainActor private final class SearchFieldSync {
    var text: String

    init(text: String = "") {
        self.text = text
    }
}
