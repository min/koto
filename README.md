<div align="center">

<img src="Docs/Assets/koto-logo.png" width="112" height="112" alt="Koto logo">

# Koto

**Streaming Markdown for Swift and SwiftUI.**

</div>

Parse Markdown, consume streaming replies, highlight code, or display a document with native SwiftUI.
This directory is a self-contained Swift 6.2 package for iOS 26, tvOS 26, and macOS 26.

| Product | Dependencies | Use it for |
| --- | --- | --- |
| `Koto` | Swift standard library | Parser, incremental updates, document model, HTML output, and syntax highlighting |
| `KotoUI` | `Koto`, SwiftUI, Foundation | Native `MarkdownView` with no UIKit or Kime node dependencies |

## Installation

In Xcode, choose **Add Local Package** and select the directory containing this manifest.
For a SwiftPM project with the standalone folder next to your app, add `.package(path: "../Koto")`
to your dependencies, then `.product(name: "KotoUI", package: "koto")` to your target.
Use the `Koto` product alone for parsing.

If you already depend on the parent Kime package, select the same products from that package instead.
Each manifest declares the same modules, so use one package source per app.

## Native SwiftUI

```swift
import KotoUI
import SwiftUI

struct Reply: View {
    let messageID: String
    let chunks: AsyncStream<String>

    var body: some View {
        ScrollView {
            MarkdownView(stream: chunks, id: messageID)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
    }
}
```

For a complete string, use `MarkdownView("# Hello\n\n**Welcome**")`. Parsing is asynchronous.
Use `MarkdownView(document: document)` for immediate display of a parsed model.
The SwiftUI product re-exports the parser.

Keep the sequence and ID stable for one reply. Change the ID when replacing a reply. SwiftUI
cancels consumption when the view disappears. If a reply must keep growing off-screen,
own the stream in your model and pass documents to the view. Use `onFailure` to handle errors.

The view renders headings, inline formatting, quotes, lists, task indicators, tables, details,
and highlighted code. It displays alternative text for images and literal text for math and raw HTML.
It opens HTTP, HTTPS, and mail links through SwiftUI. No remote images are fetched.
For cross-block selection, remote images, custom math renderers, or collection-backed documents,
use the parent package's `KimeMarkdownUI` renderer.

## Parser and streaming

```swift
import Koto

let document = MarkdownDocument(parsing: "# One\n\nTwo", options: .gitHub)
let html = document.html()

var stream = MarkdownStream()
stream.append("# One\n\n")
stream.append("Two")
let changed = stream.changedBlockIndexes
```

`MarkdownStream.consume` accepts a sendable async sequence of strings. It parses off the main actor
and waits for each update to return before requesting another chunk.

```swift
func read(_ chunks: AsyncStream<String>) async throws {
    try await MarkdownStream.consume(chunks, batchSize: 4) { document in
        print(document.blocks.count)
    }
}
```

The batch size counts chunks and defaults to one. Normal completion flushes a partial batch.
On cancellation or failure, the last delivered document stays valid. HTML output can contain raw
markup from the input. Sanitize untrusted HTML before putting it in a web view.

See the [parser reference](Docs/Markdown/Parser.md) and [highlighter reference](Docs/Markdown/Highlighting.md).
Run `swift test` from this directory. Three GFM footnote cases are recorded as known issues.

## License

[Apache 2.0](LICENSE). See [NOTICE](NOTICE) for test fixture attribution.
