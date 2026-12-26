//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation

public let apiKeyString = "zcgvnykxsfm8"
public let applicationGroupIdentifier = "group.io.getstream.iOS.ChatDemoAppSwiftUI"
public let currentUserIdRegisteredForPush = "currentUserIdRegisteredForPush"

public struct UserCredentials: Codable, Sendable {
    public let id: String
    public let name: String
    public let avatarURL: URL?
    public let token: String
    public let birthLand: String

    var isGuest: Bool {
        id == "guest"
    }

    static var guestUser: UserCredentials {
        UserCredentials(
            id: "guest",
            name: "Guest",
            avatarURL: nil,
            token: "",
            birthLand: ""
        )
    }
}

extension UserCredentials: Identifiable {
    static func builtInUsersByID(id: String) -> UserCredentials? {
        builtInUsers.filter { $0.id == id }.first
    }

    static let builtInUsers: [UserCredentials] = [
        (
            "luke_skywalker",
            "Luke Skywalker",
            "https://vignette.wikia.nocookie.net/starwars/images/2/20/LukeTLJ.jpg",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwODEsInVzZXJfaWQiOiJsdWtlX3NreXdhbGtlciJ9.fA9XdHAb1tt6KG1S50ig6iVJuWfs4wcJ6Y-O028dgi8",
            "Tatooine"
        ),
        (
            "leia_organa",
            "Leia Organa",
            "https://vignette.wikia.nocookie.net/starwars/images/f/fc/Leia_Organa_TLJ.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJsZWlhX29yZ2FuYSJ9.Ok2ds7abTRbBAT44Ohb_xaCM9o0lNGJtDO_HpT7AdYo",
            "Polis Massa"
        ),
        (
            "han_solo",
            "Han Solo",
            "https://vignette.wikia.nocookie.net/starwars/images/e/e2/TFAHanSolo.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJoYW5fc29sbyJ9.NHWVABo5OPdoHt1WFFfsGiUyuncmcLOhh7ijGni9zgI",
            "Corellia"
        ),
        (
            "lando_calrissian",
            "Lando Calrissian",
            "https://vignette.wikia.nocookie.net/starwars/images/8/8f/Lando_ROTJ.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJsYW5kb19jYWxyaXNzaWFuIn0.O_OWa2Rhl6YB4216VjzQRMIK2O58KvB66ea0qUwUpPs",
            "Socorro"
        ),
        (
            "chewbacca",
            "Chewbacca",
            "https://vignette.wikia.nocookie.net/starwars/images/4/48/Chewbacca_TLJ.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzYsInVzZXJfaWQiOiJjaGV3YmFjY2EifQ.Ot8f32czYe9XmoKmhjMrfhPy66-WELnlsqdkzuJjs-Q",
            "Kashyyyk"
        ),
        (
            "c-3po",
            "C-3PO",
            "https://vignette.wikia.nocookie.net/starwars/images/3/3f/C-3PO_TLJ_Card_Trader_Award_Card.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzYsInVzZXJfaWQiOiJjLTNwbyJ9._QAnTiPWx8tKq75uRrOgEuBVdHA5QwoV7cF7m0mjRpw",
            "Affa"
        ),
        (
            "r2-d2",
            "R2-D2",
            "https://vignette.wikia.nocookie.net/starwars/images/e/eb/ArtooTFA2-Fathead.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzgsInVzZXJfaWQiOiJyMi1kMiJ9.kC85AMQhoLWDPls2T00xpQD4SaxM3wTtiaDXxujww_k",
            "Naboo"
        ),
        (
            "anakin_skywalker",
            "Anakin Skywalker",
            "https://vignette.wikia.nocookie.net/starwars/images/6/6f/Anakin_Skywalker_RotS.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzYsInVzZXJfaWQiOiJhbmFraW5fc2t5d2Fsa2VyIn0.r0WfaHBRQeQyua-tCBXFHsmm5m3ZFvgwK5uQHQN7Eb0",
            "Tatooine"
        ),
        (
            "obi-wan_kenobi",
            "Obi-Wan Kenobi",
            "https://vignette.wikia.nocookie.net/starwars/images/4/4e/ObiWanHS-SWE.jpg",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzgsInVzZXJfaWQiOiJvYmktd2FuX2tlbm9iaSJ9.IegvLIddFt9RATK3xNKHCPn78Iov4aIumEDOlhuXgKs",
            "Stewjon"
        ),
        (
            "padme_amidala",
            "Padmé Amidala",
            "https://vignette.wikia.nocookie.net/starwars/images/b/b2/Padmegreenscrshot.jpg",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwODIsInVzZXJfaWQiOiJwYWRtZV9hbWlkYWxhIn0.f-Sll8uEGBjADjyunR4ZqjF2wnsS6clMa-QgXnB42Po",
            "Naboo"
        ),
        (
            "qui-gon_jinn",
            "Qui-Gon Jinn",
            "https://vignette.wikia.nocookie.net/starwars/images/f/f6/Qui-Gon_Jinn_Headshot_TPM.jpg",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzgsInVzZXJfaWQiOiJxdWktZ29uX2ppbm4ifQ.cXPqabVBm1JrwqZ4VqJkQKYZ2DuwetyAiUbnbiZKaRA",
            "Coruscant"
        ),
        (
            "mace_windu",
            "Mace Windu",
            "https://vignette.wikia.nocookie.net/starwars/images/5/58/Mace_ROTS.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJtYWNlX3dpbmR1In0.PxbRsh83KOdQEBWb5uPhxMkFYrJfeTuhawYitd0aVzk",
            "Haruun Kal"
        ),
        (
            "jar_jar_binks",
            "Jar Jar Binks",
            "https://vignette.wikia.nocookie.net/starwars/images/d/d2/Jar_Jar_aotc.jpg",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJqYXJfamFyX2JpbmtzIn0.q9Gy-3uN5lGguTyBR9A1mTAmM0QQw1SJccQhF2ukTw8",
            "Naboo"
        ),
        (
            "darth_maul",
            "Darth Maul",
            "https://vignette.wikia.nocookie.net/starwars/images/5/50/Darth_Maul_profile.png",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJkYXJ0aF9tYXVsIn0.FIFsp5jo8eTo0juxuupxAR-dI7mBYvm37RP7uehOoaQ",
            "Dathomir"
        ),
        (
            "count_dooku",
            "Count Dooku",
            "https://vignette.wikia.nocookie.net/starwars/images/b/b8/Dooku_Headshot.jpg",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJjb3VudF9kb29rdSJ9.VOZP3fXvcmOkcwCGdn-_WG2bllN1uox6nMOu16p7KEM",
            "Serenno"
        ),
        (
            "general_grievous",
            "General Grievous",
            "https://vignette.wikia.nocookie.net/starwars/images/d/de/Grievoushead.jpg",
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE3OTgyNzkwNzcsInVzZXJfaWQiOiJnZW5lcmFsX2dyaWV2b3VzIn0.qR8BJ-y6saqRCpfyMtdiyz4L9hD7pppHeNHcgPSm-p4",
            "Qymaen jai Sheelal"
        )
    ].map {
        UserCredentials(id: $0.0, name: $0.1, avatarURL: URL(string: $0.2)!, token: $0.3, birthLand: $0.4)
    } + [UserCredentials.guestUser]
}
