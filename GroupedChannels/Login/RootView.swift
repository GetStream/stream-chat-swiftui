//
// Copyright © 2027 Stream.io Inc. All rights reserved.
//

import SwiftUI

struct RootView: View {
    @State private var streamSession = StreamSession()
    @State private var viewState: ViewState = .loggedOut(nil)

    var body: some View {
        Group {
            switch viewState {
            case .loading:
                LoadingView()
            case .loggedIn(let viewModel):
                MainView(viewModel: viewModel, onLogOut: logOut)
            case .loggedOut(let errorMessage):
                LoginView(
                    users: LoginUser.availableUsers,
                    loginErrorMessage: errorMessage,
                    onSelectUser: { user in
                        logIn(as: user)
                    }
                )
            case .loggingOut:
                ProgressView()
            }
        }
    }

    private func logIn(as user: LoginUser) {
        viewState = .loading
        Task {
            do {
                try await streamSession.logIn(as: user)
                viewState = .loggedIn(
                    MainView.ViewModel(streamSession: streamSession)
                )
            } catch {
                print("[RootView] failed to sign in: \(error)")
                viewState = .loggedOut("Could not sign in. See the console for details.")
            }
        }
    }

    private func logOut() {
        viewState = .loggingOut
        Task {
            await streamSession.logOut()
            viewState = .loggedOut(nil)
        }
    }
}

extension RootView {
    enum ViewState {
        case loading, loggedIn(MainView.ViewModel), loggedOut(String?), loggingOut
    }
}
