//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import StreamChatSwiftUI
import SwiftUI

@MainActor class LoginViewModel: ObservableObject {
    @Published var demoUsers = UserCredentials.builtInUsers
    @Published var environment = DemoEnvironment.current {
        didSet { environmentChanged() }
    }

    @Published var loading = false
    @Published var showsConfiguration = false

    @Injected(\.chatClient) var chatClient

    func demoUserTapped(_ user: UserCredentials) {
        if user.isGuest {
            connectGuestUser(withCredentials: user)
            return
        }

        connectUser(withCredentials: user)
    }

    /// Persists the selection and replaces the client, so the next login uses the new API key.
    private func environmentChanged() {
        guard environment != DemoEnvironment.current else { return }
        DemoEnvironment.current = environment
        chatClient = .makeDemoClient()
        demoUsers = UserCredentials.builtInUsers
    }

    private func connectUser(withCredentials credentials: UserCredentials) {
        loading = true
        let token = try! Token(rawValue: credentials.token)

        chatClient.connectUser(
            userInfo: .init(
                id: credentials.id,
                name: credentials.name,
                imageURL: credentials.avatarURL,
                language: AppConfiguration.default.translationLanguage
            ),
            token: token
        ) { [weak self] error in
            if let error {
                log.error("connecting the user failed \(error)")
                return
            }
            withAnimation {
                self?.loading = false
                UnsecureRepository.shared.save(user: credentials)
                AppState.shared.userState = .loggedIn
            }
        }
    }

    private func connectGuestUser(withCredentials credentials: UserCredentials) {
        loading = true

        chatClient.connectGuestUser(
            userInfo: .init(id: credentials.id, name: credentials.name)
        ) { [weak self] error in
            if let error {
                log.error("connecting the user failed \(error)")
                return
            }
            withAnimation {
                self?.loading = false
                AppState.shared.userState = .loggedIn
            }
        }
    }
}
