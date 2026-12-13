import Foundation
import Koto
import SwiftUI

enum MarkdownText {
    static func inline(_ inlines: [MarkdownInline]) -> AttributedString {
        guard let first = inlines.first else { return AttributedString() }
        var result = render(first)
        for item in inlines.dropFirst() {
            result += render(item)
        }
        return result
    }

    private static func render(_ item: MarkdownInline) -> AttributedString {
        switch item {
        case .text(let text), .html(let text), .math(let text):
            return AttributedString(text)
        case .softBreak: return " "
        case .lineBreak: return "\n"
        case .code(let text):
            var result = AttributedString(text)
            result.inlinePresentationIntent = .code
            return result
        case .emphasis(let children):
            return styled(children, .emphasized)
        case .strong(let children):
            return styled(children, .stronglyEmphasized)
        case .strikethrough(let children):
            return styled(children, .strikethrough)
        case .link(let link):
            var result = inline(link.content)
            if let url = URL(string: link.destination),
               let scheme = url.scheme?.lowercased(), ["https", "http", "mailto"].contains(scheme) {
                result.link = url
            }
            return result
        case .image(let image):
            let alt = image.alternative.plainText
            return AttributedString(alt.isEmpty ? image.title ?? "Image" : alt)
        case .span(let span, let children):
            var result = inline(children)
            switch span {
            case .highlight: result.backgroundColor = .yellow.opacity(0.35)
            case .underline: result.underlineStyle = .single
            case .keyboard: apply(.code, to: &result)
            case .subscript: result.baselineOffset = -3
            case .superscript: result.baselineOffset = 4
            }
            return result
        }
    }

    private static func styled(_ children: [MarkdownInline], _ intent: InlinePresentationIntent) -> AttributedString {
        if children.count == 1, case .text(let string) = children.first {
            return AttributedString(string, attributes: AttributeContainer().inlinePresentationIntent(intent))
        }
        var text = inline(children)
        apply(intent, to: &text)
        return text
    }

    private static func apply(_ intent: InlinePresentationIntent, to text: inout AttributedString) {
        for run in text.runs {
            text[run.range].inlinePresentationIntent = (run.inlinePresentationIntent ?? []).union(intent)
        }
    }

    static func highlighted(_ block: MarkdownCodeBlock) -> AttributedString {
        CodeHighlight(block).text
    }

    static func applyColors(_ tokens: ArraySlice<CodeToken>, to result: inout AttributedString) {
        for token in tokens {
            let color: Color
            switch token.kind {
            case .comment: color = .secondary
            case .keyword, .tag, .attribute: color = .purple
            case .number, .constant, .type: color = .blue
            case .string, .inserted: color = .green
            case .function, .property: color = .teal
            case .deleted: color = .red
            case .variable, .operator, .punctuation: continue
            }
            guard let range = Range(NSRange(token.range), in: result) else { continue }
            result[range].foregroundColor = color
        }
    }
}
