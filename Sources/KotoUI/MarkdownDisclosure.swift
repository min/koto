import Koto
import SwiftUI

struct MarkdownDisclosure: View {
    let details: MarkdownDetails
    @State private var expanded: Bool

    init(details: MarkdownDetails) {
        self.details = details
        _expanded = State(initialValue: details.isOpen)
    }

    var body: some View {
        #if os(tvOS)
            Button { expanded.toggle() } label: {
                Text(MarkdownText.inline(details.summary))
            }
            if expanded { MarkdownBlocks(blocks: details.blocks) }
        #else
            DisclosureGroup(isExpanded: $expanded) {
                MarkdownBlocks(blocks: details.blocks)
            } label: {
                Text(MarkdownText.inline(details.summary))
            }
        #endif
    }
}
