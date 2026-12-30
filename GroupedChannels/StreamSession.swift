//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat
import class StreamChatSwiftUI.StreamChat

struct LoginUser: Identifiable, Hashable {
    let id: String
    let name: String
    let token: String
}

extension LoginUser {
    static let member01 = LoginUser(
        id: "member_01",
        name: "Member 1",
        token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoibWVtYmVyXzAxIn0.eTw0NTaQsyYDbgOC1VDlzggfqPAualOCTMWcGS-vTpU"
    )

    static let member02 = LoginUser(
        id: "member_02",
        name: "Member 2",
        token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoibWVtYmVyXzAyIn0.GTTJ1ix4AOcWeeZeTxKaYoxmo2y6tDN_letMPOKN76c"
    )

    static let member03 = LoginUser(
        id: "member_03",
        name: "Member 3",
        token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoibWVtYmVyXzAzIn0.w0acVJryW93axJ7L3P-BDqY2vsSXKIDE0xhN21l_daQ"
    )

    static let myuser01 = LoginUser(
        id: "myuser_1",
        name: "User 1",
        token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoibXl1c2VyXzEifQ.fMyRGmUzrGtBLpwh90FA4sxmcsJOwGlJOmMo0S3drxs"
    )
    
    static let myuser02 = LoginUser(
        id: "myuser_2",
        name: "User 2",
        token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoibXl1c2VyXzIifQ.P1H5FPj7Pk4fT2vIg0piWkhCppSkzIUORDYw-ZOLeSg"
    )
    
    static let availableUsers: [LoginUser] = [
        .member01,
        .member02,
        .member03,
        .myuser01,
        .myuser02
    ]
}

@MainActor final class StreamSession {
    let client: ChatClient
    private let streamChat: StreamChat
    private var connectedUser: ConnectedUser?
    
    init() {
        LogConfig.level = .debug
        LogConfig.subsystems = [.httpRequests, .webSocket]
        
        let clientConfig = ChatClientConfig(apiKeyString: "vrvdwv6pk4yz")
        client = ChatClient(config: clientConfig)
        streamChat = StreamChat(chatClient: client)
    }
    
    func logIn(as user: LoginUser) async throws {
        let token = try Token(
            rawValue: user.token
        )
        connectedUser = try await client.connectUser(
            userInfo: UserInfo(
                id: user.id,
                name: user.name
            ),
            token: token
        )
    }
    
    func logOut() async {
        await client.logout()
        connectedUser = nil
    }
    
    func createChannel() async throws {
        let channelId = ChannelId(type: .messaging, id: UUID().uuidString)
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM HH:mm:ss"
        let channelName = "Channel \(formatter.string(from: Date()))"
        
        let chat = try client.makeChat(
            with: channelId,
            name: channelName,
            members: [
                LoginUser.myuser01.id,
                LoginUser.myuser02.id
            ],
            extraData: ["group": .string("new")]
        )
        try await chat.get(watch: true)
        try await chat.sendMessage(with: "Hello")
    }
    
    func markAllRead() async throws {
        try await connectedUser?.markAllChannelsRead()
    }
    
    var connectedUserState: ConnectedUserState? {
        connectedUser?.state
    }
}
