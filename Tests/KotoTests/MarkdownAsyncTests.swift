import Koto
import Synchronization
import Testing

@Suite struct MarkdownAsyncTests {
    private enum Failure: Error { case interrupted }

    @Test func orderedUpdates() async throws {
        let chunks = AsyncStream<String> { continuation in
            for chunk in ["# One", "\n\n", "Two", " 👋", "!"] {
                continuation.yield(chunk)
            }
            continuation.finish()
        }
        let updates = Mutex<[MarkdownDocument]>([])
        try await MarkdownStream.consume(chunks, batchSize: 2) { document in
            updates.withLock { $0.append(document) }
        }
        let documents = updates.withLock { $0 }
        #expect(documents.count == 3)
        #expect(documents.last == MarkdownDocument(parsing: "# One\n\nTwo 👋!"))
        #expect(documents.first?.blocks.first?.id == documents.last?.blocks.first?.id)
    }

    @Test func propagatesProducerFailure() async {
        let chunks = AsyncThrowingStream<String, any Error> { continuation in
            continuation.yield("uncommitted")
            continuation.finish(throwing: Failure.interrupted)
        }
        await #expect(throws: Failure.interrupted) {
            try await MarkdownStream.consume(chunks, batchSize: 2) { _ in
                Issue.record("Partial batches should only appear on normal completion")
            }
        }
    }

    @Test func stopsOnCancellation() async {
        let task = Task {
            let chunks = AsyncStream<String> { continuation in
                continuation.yield("a")
                continuation.yield("b")
                continuation.finish()
            }
            try await MarkdownStream.consume(chunks) { document in
                #expect(document == MarkdownDocument(parsing: "a"))
                withUnsafeCurrentTask { $0?.cancel() }
            }
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
