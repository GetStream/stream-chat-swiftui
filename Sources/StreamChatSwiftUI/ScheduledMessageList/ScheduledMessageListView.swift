//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// View for the list of the current user's scheduled messages.
///
/// The query of the view model's controller decides which scheduled messages are listed, for example the ones of
/// a single channel.
public struct ScheduledMessageListView<Factory: ViewFactory>: View, KeyboardReadable {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @StateObject private var viewModel: ScheduledMessageListViewModel
    // A tab bar hidden through `isHidden`, like the channel list does, keeps its bottom safe area.
    @State private var hiddenTabBarBottomInset: CGFloat = 0
    @State private var keyboardShown = false

    private let viewFactory: Factory
    private let title: String
    private let embedInNavigationView: Bool

    /// Creates a scheduled message list view.
    ///
    /// - Parameters:
    ///   - viewFactory: The view factory used for creating views used by the scheduled message list.
    ///   - viewModel: The view model providing the data. It is created once, when the view first appears. A view model
    ///   listing all the scheduled messages of the current user is created when `nil`.
    ///   - title: A custom title used as the navigation bar title.
    ///   - embedInNavigationView: True, if the scheduled message list view should be embedded in a navigation stack.
    ///
    /// Changing the instance of the passed in `viewModel` does not have an effect without reloading the scheduled
    /// message list view by assigning a custom identity.
    public init(
        viewFactory: Factory = DefaultViewFactory.shared,
        viewModel: @autoclosure @escaping () -> ScheduledMessageListViewModel? = nil,
        title: String? = nil,
        embedInNavigationView: Bool = true
    ) {
        _viewModel = StateObject(wrappedValue: viewModel() ?? ViewModelsFactory.makeScheduledMessageListViewModel())
        self.viewFactory = viewFactory
        self.title = title ?? L10n.ScheduledMessages.title
        self.embedInNavigationView = embedInNavigationView
    }

    public var body: some View {
        NavigationContainerView(embedInNavigationView: embedInNavigationView) {
            VStack(spacing: 0) {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .snackBar(
                        text: $viewModel.snackBarText,
                        icon: viewModel.snackBarIcon,
                        showsSpinner: viewModel.snackBarShowsSpinner,
                        bottomOffset: tokens.spacingMd
                    )
                if let scheduledMessage = viewModel.editedScheduledMessage,
                   let channelController = viewModel.editedScheduledMessageChannelController {
                    viewFactory.makeMessageComposerViewType(
                        options: MessageComposerViewTypeOptions(
                            channelController: channelController,
                            messageController: viewModel.editedScheduledMessageThreadController,
                            quotedMessage: .constant(nil),
                            editedMessage: .constant(nil),
                            editedScheduledMessage: $viewModel.editedScheduledMessage,
                            didSaveScheduledMessage: { viewModel.editedScheduledMessageSaved() },
                            willSendMessage: {}
                        )
                    )
                    .id(scheduledMessage.id)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, keyboardShown ? 0 : hiddenTabBarBottomInset)
            .ignoresSafeArea(.container, edges: hiddenTabBarBottomInset > 0 ? .bottom : [])
            .background(Color(colors.backgroundCoreApp).ignoresSafeArea(edges: .bottom))
            .background(
                TabBarAccessor { tabBar in
                    guard horizontalSizeClass != .regular, tabBar.isHidden else { return }
                    hiddenTabBarBottomInset = tabBar.window?.safeAreaInsets.bottom ?? 0
                }
            )
            .onReceive(keyboardWillChangePublisher) { keyboardShown = $0 }
            .modifier(
                viewFactory.makeScheduledMessageListHeaderViewModifier(
                    options: ScheduledMessageListHeaderViewModifierOptions(title: title)
                )
            )
            .onAppear {
                viewModel.viewDidAppear()
            }
            .sheet(item: $viewModel.selectedScheduledMessage, onDismiss: { viewModel.actionsDismissed() }) {
                viewFactory.makeScheduledMessageListActionsView(options: actionsSheetOptions(for: $0))
            }
            .sheet(item: $viewModel.rescheduledScheduledMessage, content: rescheduleSheet)
            .modifier(ConfirmationAlertModifier(
                isPresented: $viewModel.deleteConfirmationShown,
                confirmation: viewModel.deleteConfirmation,
                onConfirm: { viewModel.deleteConfirmed() }
            ))
        }
        .accessibilityIdentifier("ScheduledMessageListView")
    }

    @ViewBuilder private var content: some View {
        switch viewModel.viewState {
        case .loading:
            viewFactory.makeScheduledMessageListLoadingView(options: ScheduledMessageListLoadingViewOptions())
                .modifier(searchableModifier)
        case .loaded:
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.scheduledMessages) { scheduledMessage in
                        ScheduledMessageListRowView(
                            viewFactory: viewFactory,
                            scheduledMessage: scheduledMessage,
                            failureText: viewModel.failureText(for: scheduledMessage),
                            onTap: { viewModel.scheduledMessageTapped(scheduledMessage) }
                        )
                        .onAppear {
                            viewModel.didAppearScheduledMessage(scheduledMessage)
                        }
                        viewFactory.makeScheduledMessageListDividerItem(
                            options: ScheduledMessageListDividerItemOptions()
                        )
                    }
                    if viewModel.isLoadingMoreScheduledMessages {
                        LoadingView()
                            .frame(height: 40)
                    }
                }
            }
            .modifier(searchableModifier)
        case .failed:
            viewFactory.makeScheduledMessageListErrorView(
                options: ScheduledMessageListErrorViewOptions(onRetry: viewModel.loadScheduledMessages)
            )
        case .empty:
            viewFactory.makeEmptyScheduledMessagesView(options: EmptyScheduledMessagesViewOptions())
        }
    }

    private func actionsSheetOptions(for scheduledMessage: ScheduledMessage) -> ScheduledMessageListActionsViewOptions {
        ScheduledMessageListActionsViewOptions(
            scheduledMessage: scheduledMessage,
            actions: viewModel.actions(for: scheduledMessage)
        )
    }

    private func rescheduleSheet(for scheduledMessage: ScheduledMessage) -> some View {
        viewFactory.makeScheduledMessageCustomTimeView(
            options: ScheduledMessageCustomTimeViewOptions(
                channelController: viewModel.channelController(of: scheduledMessage),
                usage: viewModel.rescheduleUsage,
                preview: viewModel.reschedulePreview(for: scheduledMessage),
                scheduledMessage: scheduledMessage,
                onSchedule: { viewModel.rescheduleConfirmed(at: $0) },
                onDismiss: { viewModel.rescheduledScheduledMessage = nil }
            )
        )
    }

    private var searchableModifier: some ViewModifier {
        viewFactory.styles.makeSearchableModifier(
            options: SearchableModifierOptions(searchText: $viewModel.searchText)
        )
    }
}

extension ScheduledMessageListView where Factory == DefaultViewFactory {
    /// Creates a scheduled message list view listing all the scheduled messages of the current user.
    public init() {
        self.init(viewFactory: DefaultViewFactory.shared)
    }
}

private struct ScheduledMessageListRowView<Factory: ViewFactory>: View {
    let viewFactory: Factory
    let scheduledMessage: ScheduledMessage
    let failureText: String
    let onTap: @MainActor () -> Void

    var body: some View {
        Button(action: onTap) {
            viewFactory.makeScheduledMessageListItem(
                options: ScheduledMessageListItemOptions(
                    scheduledMessage: scheduledMessage,
                    failureText: failureText
                )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
