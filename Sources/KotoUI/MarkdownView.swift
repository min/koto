import Foundation
@_exported import Koto
import SwiftUI

/// A native SwiftUI renderer. Images show alternative text and never start network requests.
public struct MarkdownView: View {
    private enum Input: Hashable {
        case text(String, MarkdownOptions)
        case stream(AnyHashable, MarkdownOptions, Int)
    }

    private typealias Update = @MainActor @Sendable (MarkdownDocument) -> Void

    private struct Paragraph: Identifiable {
        let id: MarkdownBlockID
        let text: Text
    }

    private enum Content {
        case paragraphs([Paragraph])
        case blocks([MarkdownBlock])
        case asynchronous(Input, @Sendable (@escaping Update) async throws -> Void)
    }

    private let content: Content
    private let onFailure: (@MainActor @Sendable (any Error) -> Void)?
    @State private var parsed = MarkdownDocument()

    /// Render a pre-parsed document immediately.
    public init(document: MarkdownDocument) {
        if let paragraphs = Self.prepare(document.blocks) {
            content = .paragraphs(paragraphs)
        } else {
            content = .blocks(document.blocks)
        }
        onFailure = nil
    }

    /// Parse a complete string off the main actor when it changes.
    public init(_ source: String, options: MarkdownOptions = .default) {
        content = .asynchronous(.text(source, options)) { update in
            let document = await Self.parse(source, options: options)
            try Task.checkCancellation()
            await update(document)
        }
        onFailure = nil
    }

    /// Keep the stream and its ID stable during a reply. Change the ID to start a new reply.
    public init<Chunks: AsyncSequence & Sendable>(
        stream: Chunks,
        id: AnyHashable,
        options: MarkdownOptions = .default,
        batchSize: Int = 1,
        onFailure: (@MainActor @Sendable (any Error) -> Void)? = nil
    ) where Chunks.Element == String {
        content = .asynchronous(.stream(id, options, batchSize)) { update in
            try await MarkdownStream.consume(stream, options: options, batchSize: batchSize) { document in
                await update(document)
            }
        }
        self.onFailure = onFailure
    }

    @concurrent private static func parse(_ text: String, options: MarkdownOptions) async -> MarkdownDocument {
        MarkdownDocument(parsing: text, options: options)
    }

    /// Keep a single Text per paragraph across redraws. Check the block kinds first so
    /// mixed documents never pay to format a prefix that would be discarded.
    private static func prepare(_ blocks: [MarkdownBlock]) -> [Paragraph]? {
        for block in blocks {
            guard case .paragraph = block.content else { return nil }
        }
        return blocks.compactMap { block in
            guard case .paragraph(let text) = block.content else { return nil }
            return Paragraph(id: block.id, text: Text(MarkdownText.inline(text)))
        }
    }

    public var body: some View {
        switch content {
        case .paragraphs(let paragraphs):
            VStack(alignment: .leading, spacing: 10) {
                ForEach(paragraphs) { paragraph in
                    paragraph.text
                }
            }
        case .blocks(let blocks):
            MarkdownBlocks(blocks: blocks)
        case .asynchronous(let input, let load):
            MarkdownBlocks(blocks: parsed.blocks)
                .task(id: input) {
                    guard !Task.isCancelled else { return }
                    parsed = MarkdownDocument()
                    do {
                        try await load { document in
                            if !Task.isCancelled { parsed = document }
                        }
                    } catch {
                        if !Task.isCancelled { onFailure?(error) }
                    }
                }
        }
    }
}
