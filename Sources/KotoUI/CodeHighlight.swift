import Foundation
import Koto

/// The last completed highlight for one code view. Re-lex the whole block for context,
/// but reuse the formatted prefix when both the text and the tokens still match.
struct CodeHighlight: Sendable {
    let block: MarkdownCodeBlock
    let text: AttributedString
    /// Static blocks never need a second pass. Retain tokens only while updates
    /// are reusing the previous highlight, and lex the first prefix on demand.
    private let cachedTokens: [CodeToken]?

    init(_ block: MarkdownCodeBlock, previous: CodeHighlight? = nil) {
        self.block = block
        let tokens = BuiltInCodeHighlighter().tokens(code: block.code, language: block.language) ?? []
        var result: AttributedString
        var start = 0
        if let previous, let prefix = previous.reusingPrefix(in: block, tokens: tokens) {
            cachedTokens = tokens
            result = prefix.text
            start = prefix.count
        } else {
            cachedTokens = nil
            result = AttributedString(block.code)
        }
        MarkdownText.applyColors(tokens[start...], to: &result)
        text = result
    }

    private func reusingPrefix(
        in next: MarkdownCodeBlock, tokens nextTokens: [CodeToken]
    ) -> (text: AttributedString, count: Int)? {
        guard block.info == next.info, !nextTokens.isEmpty,
              let tokens = cachedTokens ?? BuiltInCodeHighlighter().tokens(
                  code: block.code, language: block.language
              ) else { return nil }
        var count = 0
        while count < tokens.count, count < nextTokens.count, tokens[count] == nextTokens[count] {
            count += 1
        }
        guard count > 0 else { return nil }
        // A streaming fence may replace its tentative newline. Split only at a token
        // boundary that is also a valid character boundary in both versions.
        let range = NSRange(location: 0, length: tokens[count - 1].range.upperBound)
        guard let old = Range(range, in: block.code),
              let new = Range(range, in: next.code),
              block.code[old].utf8.elementsEqual(next.code[new].utf8),
              let styled = Range(range, in: text) else { return nil }
        var updated = text
        updated.replaceSubrange(styled.upperBound..., with: AttributedString(next.code[new.upperBound...]))
        return (updated, count)
    }
}
