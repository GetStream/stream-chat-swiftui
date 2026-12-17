//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

@MainActor
public protocol Styles {
    var composerPlacement: ComposerPlacement { get set }
    
    associatedtype ComposerInputViewModifier: ViewModifier
    func makeComposerInputViewModifier(options: ComposerInputModifierOptions) -> ComposerInputViewModifier
    
    associatedtype ComposerButtonViewModifier: ViewModifier
    func makeComposerButtonViewModifier(options: ComposerButtonModifierOptions) -> ComposerButtonViewModifier
    
    associatedtype ScrollToBottomButtonViewModifier: ViewModifier
    func makeScrollToBottomButtonModifier(options: ScrollToBottomButtonModifierOptions) -> ScrollToBottomButtonViewModifier
    
    associatedtype ChannelListContentModifier: ViewModifier
    /// Returns a view modifier applied to the channel list content (including both header and footer views).
    func makeChannelListContentModifier(options: ChannelListContentModifierOptions) -> ChannelListContentModifier

    associatedtype ChannelListModifier: ViewModifier
    /// Returns a view modifier applied to the channel list.
    func makeChannelListModifier(options: ChannelListModifierOptions) -> ChannelListModifier
    
    associatedtype MessageListModifier: ViewModifier
    /// Returns a view modifier applied to the message list.
    func makeMessageListModifier(options: MessageListModifierOptions) -> MessageListModifier
    
    associatedtype MessageListContainerModifier: ViewModifier
    /// Returns a view modifier applied to the message list container.
    func makeMessageListContainerModifier(options: MessageListContainerModifierOptions) -> MessageListContainerModifier

    associatedtype MessageViewModifier: ViewModifier
    /// Returns a view modifier applied to the message view.
    /// - Parameter messageModifierInfo: the message modifier info, that will be applied to the message.
    func makeMessageViewModifier(for messageModifierInfo: MessageModifierInfo) -> MessageViewModifier

    associatedtype MessageAttachmentsViewModifier: ViewModifier
    /// Returns a view modifier applied to the view that wraps a message's quoted-message reference and attachment stack.
    /// - Parameter options: Context for the message attachments view being styled.
    func makeMessageAttachmentsViewModifier(
        options: MessageAttachmentsViewModifierOptions
    ) -> MessageAttachmentsViewModifier

    associatedtype MessageAttachmentItemViewModifier: ViewModifier
    /// Returns a view modifier applied to an individual attachment item or quoted-message reference bubble.
    /// - Parameter options: Context for the attachment item or quoted-message reference bubble being styled.
    func makeMessageAttachmentItemViewModifier(
        options: MessageAttachmentItemViewModifierOptions
    ) -> MessageAttachmentItemViewModifier

    associatedtype BouncedMessageActionsModifierType: ViewModifier
    /// Returns a view modifier applied to the bounced message actions.
    ///
    /// This modifier is only used if `Utils.messageListConfig.bouncedMessagesAlertActionsEnabled` is `true`.
    /// By default the flag is true and the bounced actions are shown as an alert instead of a context menu.
    /// - Parameter viewModel: the view model of the chat channel view.
    func makeBouncedMessageActionsModifier(viewModel: ChatChannelViewModel) -> BouncedMessageActionsModifierType

    associatedtype ComposerViewModifier: ViewModifier
    /// Creates the composer view modifier, that's applied to the whole composer view.
    func makeComposerViewModifier(options: ComposerViewModifierOptions) -> ComposerViewModifier

    associatedtype SuggestionsContainerModifier: ViewModifier
    /// Creates the suggestions container modifier applied to the suggestions overlay.
    func makeSuggestionsContainerModifier(options: SuggestionsContainerModifierOptions) -> SuggestionsContainerModifier

    associatedtype ToolbarConfirmActionViewModifier: ViewModifier
    /// Returns a view modifier applied to toolbar confirm action buttons.
    func makeToolbarConfirmActionModifier(options: ToolbarConfirmActionModifierOptions) -> ToolbarConfirmActionViewModifier

    associatedtype ScheduledMessageComposerContainerModifier: ViewModifier
    /// Returns a view modifier that shows the composer views for scheduling a message with a navigation bar, as tall as their content.
    func makeScheduledMessageComposerContainerModifier(
        options: ScheduledMessageComposerContainerModifierOptions
    ) -> ScheduledMessageComposerContainerModifier

    associatedtype ScheduledMessageListActionsContainerModifier: ViewModifier
    /// Returns a view modifier that shows the actions of a scheduled message as tall as their content.
    func makeScheduledMessageListActionsContainerModifier(
        options: ScheduledMessageListActionsContainerModifierOptions
    ) -> ScheduledMessageListActionsContainerModifier

    associatedtype SearchableModifierType: ViewModifier
    /// Returns a view modifier that adds search functionality to a view.
    ///
    /// On iOS 17.1+, this uses the native `.searchable` API integrated in the navigation bar.
    /// On older versions, this falls back to a custom inline ``SearchBar``.
    func makeSearchableModifier(options: SearchableModifierOptions) -> SearchableModifierType
}

extension Styles {
    public func makeChannelListContentModifier(options: ChannelListContentModifierOptions) -> some ViewModifier {
        EmptyViewModifier()
    }
    
    public func makeChannelListModifier(options: ChannelListModifierOptions) -> some ViewModifier {
        EmptyViewModifier()
    }
    
    public func makeMessageListModifier(options: MessageListModifierOptions) -> some ViewModifier {
        EmptyViewModifier()
    }
    
    public func makeMessageListContainerModifier(options: MessageListContainerModifierOptions) -> some ViewModifier {
        EmptyViewModifier()
    }
    
    public func makeMessageViewModifier(for messageModifierInfo: MessageModifierInfo) -> some ViewModifier {
        MessageBubbleModifier(
            message: messageModifierInfo.message,
            isFirst: messageModifierInfo.isFirst,
            injectedBackgroundColor: messageModifierInfo.injectedBackgroundColor,
            cornerRadius: messageModifierInfo.cornerRadius,
            forceLeftToRight: messageModifierInfo.forceLeftToRight
        )
    }

    public func makeMessageAttachmentsViewModifier(
        options: MessageAttachmentsViewModifierOptions
    ) -> some ViewModifier {
        DefaultMessageAttachmentsViewModifier(styles: self, options: options)
    }

    public func makeMessageAttachmentItemViewModifier(
        options: MessageAttachmentItemViewModifierOptions
    ) -> some ViewModifier {
        DefaultMessageAttachmentItemViewModifier(options: options)
    }
    
    public func makeBouncedMessageActionsModifier(viewModel: ChatChannelViewModel) -> some ViewModifier {
        BouncedMessageActionsModifier(viewModel: viewModel)
    }
    
    public func makeComposerViewModifier(options: ComposerViewModifierOptions) -> some ViewModifier {
        EmptyViewModifier()
    }

    public func makeScrollToBottomButtonModifier(options: ScrollToBottomButtonModifierOptions) -> some ViewModifier {
        RegularScrollToBottomButtonModifier()
    }
    
    public func makeToolbarConfirmActionModifier(options: ToolbarConfirmActionModifierOptions) -> some ViewModifier {
        DefaultToolbarConfirmActionModifier()
    }

    public func makeScheduledMessageComposerContainerModifier(
        options: ScheduledMessageComposerContainerModifierOptions
    ) -> some ViewModifier {
        DefaultScheduledMessageComposerContainerModifier()
    }

    public func makeScheduledMessageListActionsContainerModifier(
        options: ScheduledMessageListActionsContainerModifierOptions
    ) -> some ViewModifier {
        DefaultScheduledMessageListActionsContainerModifier()
    }

    public func makeSearchableModifier(options: SearchableModifierOptions) -> some ViewModifier {
        DefaultSearchableModifier(
            searchText: options.searchText,
            prompt: options.prompt,
            isPresented: options.isPresented
        )
    }
}

public class LiquidGlassStyles: Styles {
    @Injected(\.tokens) var tokens

    public var composerPlacement: ComposerPlacement = .floating
    
    public init() {}
    
    public func makeComposerInputViewModifier(options: ComposerInputModifierOptions) -> some ViewModifier {
        LiquidGlassModifier(
            shape: .roundedRect(tokens.radius3xl),
            isInteractive: true
        )
    }
    
    public func makeComposerButtonViewModifier(options: ComposerButtonModifierOptions) -> some ViewModifier {
        LiquidGlassModifier(shape: .circle, isInteractive: true)
    }
    
    public func makeScrollToBottomButtonModifier(options: ScrollToBottomButtonModifierOptions) -> some ViewModifier {
        LiquidGlassScrollToBottomButtonModifier()
    }
    
    public func makeSuggestionsContainerModifier(options: SuggestionsContainerModifierOptions) -> some ViewModifier {
        SuggestionsLiquidGlassContainerModifier()
    }
}

public class RegularStyles: Styles {
    public var composerPlacement: ComposerPlacement = .docked
    
    public init() {}
    
    public func makeComposerInputViewModifier(options: ComposerInputModifierOptions) -> some ViewModifier {
        RegularInputViewModifier()
    }
    
    public func makeComposerButtonViewModifier(options: ComposerButtonModifierOptions) -> some ViewModifier {
        RegularButtonViewModifier()
    }
    
    public func makeScrollToBottomButtonModifier(options: ScrollToBottomButtonModifierOptions) -> some ViewModifier {
        RegularScrollToBottomButtonModifier()
    }
    
    public func makeComposerViewModifier(options: ComposerViewModifierOptions) -> some ViewModifier {
        ComposerBackgroundRegularViewModifier()
    }
    
    public func makeSuggestionsContainerModifier(options: SuggestionsContainerModifierOptions) -> some ViewModifier {
        SuggestionsRegularContainerModifier()
    }
}

public struct RegularInputViewModifier: ViewModifier {
    @Injected(\.colors) var colors
    @Injected(\.tokens) var tokens

    public init() {}

    public func body(content: Content) -> some View {
        content
            .background(Color(colors.backgroundCoreElevation1))
            .modifier(BorderModifier(shape: .roundedRect(cornerRadius)))
    }

    private var cornerRadius: CGFloat {
        tokens.radius3xl
    }
}

public struct RegularButtonViewModifier: ViewModifier {
    @Injected(\.colors) var colors
    
    public init() {}
    
    public func body(content: Content) -> some View {
        content
            .background(Color(colors.backgroundCoreElevation1))
            .modifier(BorderModifier(shape: .circle))
    }
}

public class ComposerInputModifierOptions {
    public let keyboardShown: Bool
    
    public init(keyboardShown: Bool) {
        self.keyboardShown = keyboardShown
    }
}

public class ComposerButtonModifierOptions {
    public init() {}
}

public class ScrollToBottomButtonModifierOptions {
    public init() {}
}

public class ToolbarConfirmActionModifierOptions {
    public init() {}
}

/// Options for creating the view modifier of the composer views for scheduling a message.
public final class ScheduledMessageComposerContainerModifierOptions {
    /// Creates the options.
    public init() {}
}

struct DefaultScheduledMessageComposerContainerModifier: ViewModifier {
    func body(content: Content) -> some View {
        NavigationContainerView {
            content.fittingSheetHeight()
        }
    }
}

/// Options for creating the view modifier of the actions of a scheduled message.
public final class ScheduledMessageListActionsContainerModifierOptions {
    /// Creates the options.
    public init() {}
}

struct DefaultScheduledMessageListActionsContainerModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.fittingSheetHeight()
    }
}

/// Options for styling the view that wraps a message's attachment stack.
public final class MessageAttachmentsViewModifierOptions {
    /// The message whose attachments are displayed.
    public let message: ChatMessage
    /// Whether this message is the first message in a message group.
    public let isFirst: Bool

    /// Creates options for styling a message attachments view.
    /// - Parameters:
    ///   - message: The message whose attachments are displayed.
    ///   - isFirst: Whether this message is the first message in a message group.
    public init(message: ChatMessage, isFirst: Bool) {
        self.message = message
        self.isFirst = isFirst
    }
}

/// Options for styling an individual attachment item or quoted-message reference bubble.
public final class MessageAttachmentItemViewModifierOptions {
    /// The message that owns the attachment item or quoted-message reference bubble.
    public let message: ChatMessage
    /// Whether this message is the first message in a message group.
    public let isFirst: Bool
    /// The attachment type being styled, or `nil` when styling a quoted-message reference bubble.
    public let attachmentType: AttachmentType?

    /// Creates options for styling an attachment item or quoted-message reference bubble.
    /// - Parameters:
    ///   - message: The message that owns the attachment item or quoted-message reference bubble.
    ///   - isFirst: Whether this message is the first message in a message group.
    ///   - attachmentType: The attachment type being styled, or `nil` for quoted-message reference bubbles.
    public init(
        message: ChatMessage,
        isFirst: Bool,
        attachmentType: AttachmentType? = nil
    ) {
        self.message = message
        self.isFirst = isFirst
        self.attachmentType = attachmentType
    }
}

public struct ComposerBackgroundRegularViewModifier: ViewModifier {
    @Injected(\.colors) var colors

    public init() {}

    public func body(content: Content) -> some View {
        content
            .background(Color(colors.backgroundCoreElevation1))
    }
}

public class SuggestionsContainerModifierOptions {
    public init() {}
}

public struct SuggestionsRegularContainerModifier: ViewModifier {
    @Injected(\.colors) var colors

    public init() {}

    public func body(content: Content) -> some View {
        VStack(spacing: 0) {
            Divider()
            content
        }
        .background(Color(colors.backgroundCoreElevation1))
    }
}

public struct SuggestionsLiquidGlassContainerModifier: ViewModifier {
    @Injected(\.tokens) var tokens

    public init() {}

    public func body(content: Content) -> some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: tokens.radius3xl))
            .modifier(
                LiquidGlassModifier(shape: .roundedRect(tokens.radius3xl))
            )
            .padding(.horizontal, tokens.spacingMd)
    }
}

public struct RegularScrollToBottomButtonModifier: ViewModifier {
    @Injected(\.colors) var colors
    @Injected(\.tokens) var tokens

    public init() {}

    public func body(content: Content) -> some View {
        content
            .background(
                Circle()
                    .fill(Color(colors.backgroundCoreElevation1))
                    .shadow(
                        color: Color(tokens.lightElevation3.color),
                        radius: tokens.lightElevation3.blur / 2,
                        x: tokens.lightElevation3.x,
                        y: tokens.lightElevation3.y
                    )
            )
    }
}

/// Styles a toolbar confirm action button using the native platform appearance.
///
/// On iOS 26+, applies a glass button style with the accent tint.
/// On earlier versions, falls back to a solid primary ``StreamButtonStyle``.
public struct DefaultToolbarConfirmActionModifier: ViewModifier {
    @Injected(\.colors) private var colors

    public init() {}

    public func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content
                .buttonStyle(.borderedProminent)
                .tint(Color(colors.accentPrimary))
        } else {
            solidStyle(content: content)
        }
    }

    private func solidStyle(content: Content) -> some View {
        content.buttonStyle(
            StreamButtonStyle(
                role: .primary,
                style: .solid,
                size: .medium,
                isIconOnly: true
            )
        )
    }
}

public struct LiquidGlassScrollToBottomButtonModifier: ViewModifier {
    public init() {}

    public func body(content: Content) -> some View {
        content
            .modifier(LiquidGlassModifier(shape: .circle, isInteractive: true))
            .offset(y: 12)
    }
}

// MARK: - Searchable

/// Options for creating the searchable view modifier.
public final class SearchableModifierOptions {
    public let searchText: Binding<String>
    public let prompt: String
    /// True while the search field is active. `nil` when the caller does not track it.
    public let isPresented: Binding<Bool>?

    public init(
        searchText: Binding<String>,
        prompt: String? = nil,
        isPresented: Binding<Bool>? = nil
    ) {
        self.searchText = searchText
        self.prompt = prompt ?? L10n.Message.Search.title
        self.isPresented = isPresented
    }
}

/// A view modifier that adds search functionality using the native `.searchable` API
/// on iOS 17.1+ and falls back to an inline ``SearchBar`` on older versions.
public struct DefaultSearchableModifier: ViewModifier {
    @Binding var searchText: String
    let prompt: String
    var isPresented: Binding<Bool>?

    public init(searchText: Binding<String>, prompt: String, isPresented: Binding<Bool>? = nil) {
        _searchText = searchText
        self.prompt = prompt
        self.isPresented = isPresented
    }

    public func body(content: Content) -> some View {
        if #available(iOS 17.1, *) {
            // The display mode stays .automatic. Reading it from the text makes a new placement on every
            // binding write, and the search session is rebuilt the first time the field is focused.
            searchableContent(content)
                .searchPresentationToolbarBehavior(.avoidHidingContent)
                .background(
                    SearchBarScrollVisibilityReader(
                        hidesWhenScrolling: searchText.isEmpty && isPresented?.wrappedValue != true
                    )
                )
                .modifier(EmptySearchDismissal(searchText: searchText, isPresented: isPresented))
        } else {
            VStack(spacing: 0) {
                SearchBar(text: $searchText, isEditing: isPresented)
                content
            }
        }
    }

    @ViewBuilder
    @available(iOS 17.1, *)
    private func searchableContent(_ content: Content) -> some View {
        if let isPresented {
            content.searchable(
                text: $searchText,
                isPresented: isPresented,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: Text(prompt)
            )
        } else {
            content.searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: Text(prompt)
            )
        }
    }
}

// An empty search that loses focus closes, since on iPad the field has no Cancel button to leave it.
@available(iOS 17.1, *)
private struct EmptySearchDismissal: ViewModifier {
    let searchText: String
    let isPresented: Binding<Bool>?
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .searchFocused($isFocused)
                .onChange(of: isFocused) { _, isFocused in
                    if !isFocused { dismissIfEmpty() }
                }
        } else {
            content
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                    dismissIfEmpty()
                }
        }
    }

    private func dismissIfEmpty() {
        guard searchText.isEmpty, isPresented?.wrappedValue == true else { return }
        isPresented?.wrappedValue = false
    }
}

private struct SearchBarScrollVisibilityReader: View {
    var hidesWhenScrolling: Bool

    var body: some View {
        SearchBarScrollVisibility(hidesWhenScrolling: hidesWhenScrolling)
    }
}

private struct SearchBarScrollVisibility: UIViewControllerRepresentable {
    var hidesWhenScrolling: Bool

    func makeUIViewController(context: Context) -> ViewController {
        let controller = ViewController()
        controller.hidesWhenScrolling = hidesWhenScrolling
        return controller
    }

    func updateUIViewController(_ controller: ViewController, context: Context) {
        controller.hidesWhenScrolling = hidesWhenScrolling
    }

    final class ViewController: UIViewController {
        var hidesWhenScrolling = true {
            didSet {
                guard hidesWhenScrolling != oldValue else { return }
                apply()
            }
        }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
            view.isHidden = true
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            apply()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            apply()
        }

        private func apply() {
            guard let item = searchNavigationItem,
                  item.hidesSearchBarWhenScrolling != hidesWhenScrolling else { return }
            item.hidesSearchBarWhenScrolling = hidesWhenScrolling
        }

        private var searchNavigationItem: UINavigationItem? {
            var current: UIViewController? = self
            while let controller = current {
                if controller.navigationItem.searchController != nil {
                    return controller.navigationItem
                }
                current = controller.parent
            }
            return nil
        }
    }
}

struct BorderModifier<BackgroundShape: Shape>: ViewModifier {
    @Injected(\.colors) var colors

    var shape: BackgroundShape

    func body(content: Content) -> some View {
        content
            .clipShape(shape)
            .overlay(
                shape
                    .stroke(Color(colors.buttonSecondaryBorder), lineWidth: 1)
            )
    }
}
