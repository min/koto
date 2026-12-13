@testable import KotoUI
import SwiftUI
import Testing

@Suite struct MarkdownViewTests {
    @Test func nestedFormattingAndLinks() throws {
        let text = MarkdownText.inline([
            .strong([.emphasis([.text("Hello")])]),
            .link(MarkdownLink(destination: "https://example.com", content: [.text(" link")])),
        ])
        let first = try #require(text.runs.first)
        #expect(first.inlinePresentationIntent == [.stronglyEmphasized, .emphasized])
        #expect(text.runs.last?.link?.host == "example.com")
    }

    @Test func adjacentStylesStaySeparate() {
        let text = MarkdownText.inline([
            .strong([.text("你好")]), .text(" 👋🏾 "), .span(.keyboard, [.emphasis([.text("K")])]),
        ])
        #expect(String(text.characters) == "你好 👋🏾 K")
        #expect(text.runs.map(\.inlinePresentationIntent) == [.stronglyEmphasized, nil, [.code, .emphasized]])
        #expect(MarkdownText.inline([]).characters.isEmpty)
    }

    @MainActor @Test func paragraphRenderingMatchesBlockRenderer() throws {
        let document = MarkdownDocument(parsing: "**Hello** world\n\nA [link](https://example.com) and `code`.")
        #expect(document.blocks.count == 2)
        let view = MarkdownView(document: document).frame(width: 240)
        let reference = MarkdownBlocks(blocks: document.blocks).frame(width: 240)
        let image = try #require(ImageRenderer(content: view).cgImage)
        let expected = try #require(ImageRenderer(content: reference).cgImage)
        #expect(image.width == expected.width)
        #expect(image.height == expected.height)
        #expect(image.height > 0)
    }

    @Test func untrustedContent() {
        let text = MarkdownText.inline([
            .image(MarkdownImage(source: "https://example.com/tracker", alternative: [.text("photo")])),
            .link(MarkdownLink(destination: "javascript:alert(1)", content: [.text(" link")])),
        ])
        #expect(String(text.characters) == "photo link")
        #expect(text.runs.allSatisfy { $0.link == nil })
    }

    @Test func highlightingPreservesUnicode() {
        let code = "let greeting = \"👋🏾 café\" // hi\n"
        let text = MarkdownText.highlighted(MarkdownCodeBlock(info: "swift", code: code))
        var expected = AttributedString("let", attributes: AttributeContainer().foregroundColor(Color.purple))
        expected += AttributedString(" greeting = ")
        expected += AttributedString("\"👋🏾 café\"", attributes: AttributeContainer().foregroundColor(Color.green))
        expected += AttributedString(" ")
        expected += AttributedString("// hi", attributes: AttributeContainer().foregroundColor(Color.secondary))
        expected += AttributedString("\n")
        #expect(text == expected)
    }

    @Test func highlightingPreservesUnstyledCode() {
        let code = "a += b * (c / d)\r\n"
        for language in ["swift", "unknown"] {
            let block = MarkdownCodeBlock(info: language, code: code)
            #expect(MarkdownText.highlighted(block) == AttributedString(code))
        }
    }

    @MainActor @Test func renderDocument() throws {
        let document = MarkdownDocument(parsing: """
        # Hello

        > One **two**
        >
        > - [x] Task
        > - More

        | A | B |
        |---|--:|
        | 1 | 2 |

        ```swift
        let x = 1
        ```
        """)
        let view = MarkdownView(document: document).frame(width: 320)
        let renderer = ImageRenderer(content: view)
        let image = try #require(renderer.cgImage)
        #expect(image.width == 320)
        #expect(image.height > 100)
    }
}
