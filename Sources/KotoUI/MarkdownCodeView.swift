import Koto
import SwiftUI

struct MarkdownCodeView: View {
    let code: MarkdownCodeBlock
    @State private var highlighted: CodeHighlight?

    private var displayedCode: Text {
        if let highlighted, highlighted.block == code {
            return Text(highlighted.text)
        }
        return Text(verbatim: code.code)
    }

    var body: some View {
        ScrollView(.horizontal) {
            displayedCode
                .font(.system(.body, design: .monospaced))
                .padding(12)
        }
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
        .task(id: code) {
            guard !Task.isCancelled, highlighted?.block != code else { return }
            let result = await Self.highlight(code, previous: highlighted)
            if !Task.isCancelled { highlighted = result }
        }
    }

    @concurrent private static func highlight(
        _ block: MarkdownCodeBlock, previous: CodeHighlight?
    ) async -> CodeHighlight {
        CodeHighlight(block, previous: previous)
    }
}
