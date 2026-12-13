@testable import KotoUI
import Testing

@Suite struct CodeHighlightTests {
    @Test func streamedFenceMatchesFullHighlighting() throws {
        var stream = MarkdownStream()
        var previous: CodeHighlight?
        for chunk in ["```swift\nlet", " value = ", "foo", "(", "1", ")\n/* ", "👋🏾", "\n*/\n", "print(value)\n", "```"] {
            stream.append(chunk)
            let first = try #require(stream.document.blocks.first)
            guard case .codeBlock(let block) = first.content else {
                Issue.record("Expected a fenced code block")
                return
            }
            let current = CodeHighlight(block, previous: previous)
            #expect(current.text == MarkdownText.highlighted(block))
            previous = current
        }
    }

    @Test func replacementsMatchFullHighlighting() {
        var previous: CodeHighlight?
        for (language, code) in [
            ("swift", "let foo = 1"),
            ("swift", "let bar = 2"),
            ("swift", "let bar = 2\u{301}"),
            ("swift", "let bar = \"é\""),
            ("swift", "let bar = \"e\u{301}\""),
            ("swift", "let"),
            ("python", "let"),
            ("unknown", "let"),
            ("swift", ""),
        ] {
            let block = MarkdownCodeBlock(info: language, code: code)
            let current = CodeHighlight(block, previous: previous)
            #expect(current.text == MarkdownText.highlighted(block))
            #expect(String(current.text.characters).utf8.elementsEqual(code.utf8))
            previous = current
        }
    }
}
