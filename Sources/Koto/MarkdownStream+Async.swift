public extension MarkdownStream {
    /// Parse an async source off the main actor. Each delivery completes before the next
    /// chunk is requested. Normal completion flushes any partial batch.
    @concurrent static func consume<Chunks: AsyncSequence & Sendable>(
        _ chunks: Chunks,
        options: MarkdownOptions = .default,
        batchSize: Int = 1,
        onUpdate: @Sendable (MarkdownDocument) async throws -> Void
    ) async throws where Chunks.Element == String {
        precondition(batchSize > 0, "A Markdown batch needs at least one chunk")
        try Task.checkCancellation()
        var stream = MarkdownStream(options: options)
        var pending = ""
        var count = 0
        for try await chunk in chunks {
            try Task.checkCancellation()
            pending += chunk
            count += 1
            if count == batchSize {
                stream.append(pending)
                try Task.checkCancellation()
                try await onUpdate(stream.document)
                try Task.checkCancellation()
                pending = ""
                count = 0
            }
        }
        try Task.checkCancellation()
        if count > 0 {
            stream.append(pending)
            try Task.checkCancellation()
            try await onUpdate(stream.document)
            try Task.checkCancellation()
        }
    }
}
