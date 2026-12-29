//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChatSwiftUI
import SwiftUI
import XCTest

final class UnifiedSearchTextHighlighter_Tests: XCTestCase {
    func test_segments_matchIgnoringCaseAndDiacritics() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "Ask Matéo about it", matching: "mateo")

        XCTAssertEqual(
            segments,
            [.init(text: "Ask ", isMatch: false), .init(text: "Matéo", isMatch: true), .init(text: " about it", isMatch: false)]
        )
    }

    func test_segments_matchEveryOccurrence() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "Mateo, ask Mateo", matching: "Mateo")

        XCTAssertEqual(
            segments,
            [.init(text: "Mateo", isMatch: true), .init(text: ", ask ", isMatch: false), .init(text: "Mateo", isMatch: true)]
        )
    }

    func test_segments_matchTheWordsOfTheQuery() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "The launch has a new date", matching: "launch date")

        XCTAssertEqual(
            segments,
            [
                .init(text: "The ", isMatch: false),
                .init(text: "launch", isMatch: true),
                .init(text: " has a new ", isMatch: false),
                .init(text: "date", isMatch: true)
            ]
        )
    }

    func test_segments_mergeOverlappingMatches() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "launch date today", matching: "launch date")

        XCTAssertEqual(segments, [.init(text: "launch date", isMatch: true), .init(text: " today", isMatch: false)])
    }

    func test_segments_doNotMatchInTheMiddleOfAWord() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "Pairing in the main room", matching: "in")

        XCTAssertEqual(
            segments,
            [.init(text: "Pairing ", isMatch: false), .init(text: "in", isMatch: true), .init(text: " the main room", isMatch: false)]
        )
    }

    func test_segments_matchTheStartOfAWord() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "(Mateos) remate", matching: "mate")

        XCTAssertEqual(
            segments,
            [.init(text: "(", isMatch: false), .init(text: "Mate", isMatch: true), .init(text: "os) remate", isMatch: false)]
        )
    }

    func test_segments_withoutAMatch_returnTheWholeText() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "Nothing here", matching: "Mateo")

        XCTAssertEqual(segments, [.init(text: "Nothing here", isMatch: false)])
    }

    func test_segments_joinTheLinesOfTheText() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "Hello\n\nMateo", matching: "Mateo")

        XCTAssertEqual(segments, [.init(text: "Hello ", isMatch: false), .init(text: "Mateo", isMatch: true)])
    }

    func test_segments_whenQueryIsEmpty_returnTheWholeTextWithoutMatch() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "Hello Mateo", matching: "   ")

        XCTAssertEqual(segments, [.init(text: "Hello Mateo", isMatch: false)])
    }

    func test_segments_whenQueryHasDuplicateWords_highlightEachMatchOnce() {
        let segments = UnifiedSearchTextHighlighter.segments(of: "Ask Mateo about Mateo", matching: "Mateo mateo")

        XCTAssertEqual(
            segments,
            [
                .init(text: "Ask ", isMatch: false),
                .init(text: "Mateo", isMatch: true),
                .init(text: " about ", isMatch: false),
                .init(text: "Mateo", isMatch: true)
            ]
        )
    }

    @available(iOS 15, *)
    @MainActor func test_attributedText_appliesDefaultHighlightAndOptionalMatchFont() {
        let matchFont = Font.subheadline.weight(.semibold)
        let attributed = UnifiedSearchTextHighlighter.attributedText(
            of: "Ask Mateo about it",
            matching: "mateo",
            style: .init(
                defaultForeground: .gray,
                matchForeground: .black,
                matchBackground: .yellow,
                matchFont: matchFont
            )
        )

        let runs = Array(attributed.runs)
        XCTAssertEqual(runs.count, 3)

        XCTAssertEqual(String(attributed[runs[0].range].characters), "Ask ")
        XCTAssertEqual(runs[0].foregroundColor, .gray)
        XCTAssertNil(runs[0].backgroundColor)
        XCTAssertNil(runs[0].font)

        XCTAssertEqual(String(attributed[runs[1].range].characters), "Mateo")
        XCTAssertEqual(runs[1].foregroundColor, .black)
        XCTAssertEqual(runs[1].backgroundColor, .yellow)
        XCTAssertEqual(runs[1].font, matchFont)

        XCTAssertEqual(String(attributed[runs[2].range].characters), " about it")
        XCTAssertEqual(runs[2].foregroundColor, .gray)
        XCTAssertNil(runs[2].backgroundColor)
        XCTAssertNil(runs[2].font)
    }

    @available(iOS 15, *)
    @MainActor func test_attributedText_withoutMatchFont_keepsBaseFontOnMatches() {
        let attributed = UnifiedSearchTextHighlighter.attributedText(
            of: "@mateo.ruiz",
            matching: "Mateo",
            style: .init(
                defaultForeground: .gray,
                matchForeground: .black,
                matchBackground: .yellow
            )
        )

        let runs = Array(attributed.runs)
        XCTAssertEqual(runs.count, 3)

        XCTAssertEqual(String(attributed[runs[0].range].characters), "@")
        XCTAssertEqual(runs[0].foregroundColor, .gray)
        XCTAssertNil(runs[0].backgroundColor)

        XCTAssertEqual(String(attributed[runs[1].range].characters), "mateo")
        XCTAssertEqual(runs[1].foregroundColor, .black)
        XCTAssertEqual(runs[1].backgroundColor, .yellow)
        XCTAssertNil(runs[1].font)

        XCTAssertEqual(String(attributed[runs[2].range].characters), ".ruiz")
        XCTAssertEqual(runs[2].foregroundColor, .gray)
        XCTAssertNil(runs[2].backgroundColor)
    }

    @available(iOS 15, *)
    @MainActor func test_attributedText_withCustomHighlight_usesCustomStyleAndFallsBackToDefaultForeground() {
        let attributed = UnifiedSearchTextHighlighter.attributedText(
            of: "Ask Mateo",
            matching: "Mateo",
            style: .init(
                defaultForeground: .gray,
                matchForeground: .black,
                matchBackground: .yellow,
                matchFont: Font.subheadline.weight(.semibold)
            )
        ) { segment in
            var piece = AttributedString(segment.text)
            if segment.isMatch {
                piece.foregroundColor = .blue
                piece.inlinePresentationIntent = .stronglyEmphasized
            }
            return piece
        }

        let runs = Array(attributed.runs)
        XCTAssertEqual(runs.count, 2)

        XCTAssertEqual(String(attributed[runs[0].range].characters), "Ask ")
        XCTAssertEqual(runs[0].foregroundColor, .gray)
        XCTAssertNil(runs[0].backgroundColor)

        XCTAssertEqual(String(attributed[runs[1].range].characters), "Mateo")
        XCTAssertEqual(runs[1].foregroundColor, .blue)
        XCTAssertNil(runs[1].backgroundColor)
        XCTAssertNil(runs[1].font)
        XCTAssertEqual(runs[1].inlinePresentationIntent, .stronglyEmphasized)
    }

    func test_segmentsMatchingTerms_highlightsStemmedAndInflectedWords() {
        let segments = UnifiedSearchTextHighlighter.segments(
            of: "Test this well-tested code, testing again",
            matchingTerms: ["test", "tested", "testing"]
        )

        XCTAssertEqual(
            segments,
            [
                .init(text: "Test", isMatch: true),
                .init(text: " this well-", isMatch: false),
                .init(text: "tested", isMatch: true),
                .init(text: " code, ", isMatch: false),
                .init(text: "testing", isMatch: true),
                .init(text: " again", isMatch: false)
            ]
        )
    }

    func test_segmentsMatchingTerms_highlightsNonPrefixStemmedWord() {
        let segments = UnifiedSearchTextHighlighter.segments(
            of: "Big party tonight",
            matchingTerms: ["party"]
        )

        XCTAssertEqual(
            segments,
            [
                .init(text: "Big ", isMatch: false),
                .init(text: "party", isMatch: true),
                .init(text: " tonight", isMatch: false)
            ]
        )
    }

    func test_segmentsMatchingTerms_requiresWholeWordBoundaries() {
        let segments = UnifiedSearchTextHighlighter.segments(
            of: "A test testimonial retest",
            matchingTerms: ["test"]
        )

        XCTAssertEqual(
            segments,
            [
                .init(text: "A ", isMatch: false),
                .init(text: "test", isMatch: true),
                .init(text: " testimonial retest", isMatch: false)
            ]
        )
    }

    func test_segmentsMatchingTerms_matchesDiacriticsApostrophesEmojisAndCJK() {
        XCTAssertEqual(
            UnifiedSearchTextHighlighter.segments(of: "Meet at John's Café 🔥", matchingTerms: ["john's", "café", "🔥"]),
            [
                .init(text: "Meet at ", isMatch: false),
                .init(text: "John's", isMatch: true),
                .init(text: " ", isMatch: false),
                .init(text: "Café", isMatch: true),
                .init(text: " ", isMatch: false),
                .init(text: "🔥", isMatch: true)
            ]
        )

        XCTAssertEqual(
            UnifiedSearchTextHighlighter.segments(of: "私は東京タワーに行く", matchingTerms: ["東京"]),
            [
                .init(text: "私は", isMatch: false),
                .init(text: "東京", isMatch: true),
                .init(text: "タワーに行く", isMatch: false)
            ]
        )
    }

    func test_segmentsMatchingTerms_matchesLatinWordAdjacentToCJK() {
        let expected: [UnifiedSearchTextHighlighter.Segment] = [
            .init(text: "我用", isMatch: false),
            .init(text: "iPhone", isMatch: true),
            .init(text: "拍照", isMatch: false)
        ]

        XCTAssertEqual(
            UnifiedSearchTextHighlighter.segments(of: "我用iPhone拍照", matchingTerms: ["iphone"]),
            expected
        )
        XCTAssertEqual(
            UnifiedSearchTextHighlighter.segments(of: "我用iPhone拍照", matching: "iphone"),
            expected
        )
    }

    func test_segmentsMatchingTerms_whenEmptyOrWhitespace_returnsWholeTextWithoutMatch() {
        XCTAssertEqual(
            UnifiedSearchTextHighlighter.segments(of: "Hello Mateo", matchingTerms: []),
            [.init(text: "Hello Mateo", isMatch: false)]
        )
        XCTAssertEqual(
            UnifiedSearchTextHighlighter.segments(of: "Hello Mateo", matchingTerms: ["  "]),
            [.init(text: "Hello Mateo", isMatch: false)]
        )
    }

    @available(iOS 15, *)
    @MainActor func test_attributedTextMatchingTerms_appliesStyleOnlyToWholeWords() {
        let matchFont = Font.subheadline.weight(.semibold)
        let attributed = UnifiedSearchTextHighlighter.attributedText(
            of: "A test testimonial",
            matchingTerms: ["test"],
            style: .init(
                defaultForeground: .gray,
                matchForeground: .black,
                matchBackground: .yellow,
                matchFont: matchFont
            )
        )

        let runs = Array(attributed.runs)
        XCTAssertEqual(runs.count, 3)

        XCTAssertEqual(String(attributed[runs[0].range].characters), "A ")
        XCTAssertEqual(runs[0].foregroundColor, .gray)
        XCTAssertNil(runs[0].backgroundColor)

        XCTAssertEqual(String(attributed[runs[1].range].characters), "test")
        XCTAssertEqual(runs[1].foregroundColor, .black)
        XCTAssertEqual(runs[1].backgroundColor, .yellow)
        XCTAssertEqual(runs[1].font, matchFont)

        XCTAssertEqual(String(attributed[runs[2].range].characters), " testimonial")
        XCTAssertEqual(runs[2].foregroundColor, .gray)
        XCTAssertNil(runs[2].backgroundColor)
    }
}
