import Koto
import SwiftUI

struct MarkdownBlockView: View, Equatable {
    let content: MarkdownBlock.Content

    var body: some View {
        switch content {
        case .paragraph(let text):
            Text(MarkdownText.inline(text))
        case .heading(let level, let text):
            Text(MarkdownText.inline(text))
                .font(headingFont(level))
                .accessibilityAddTraits(.isHeader)
        case .blockQuote(let blocks):
            MarkdownBlocks(blocks: blocks)
                .foregroundStyle(.secondary)
                .padding(.leading, 12)
                .overlay(alignment: .leading) { Rectangle().fill(.secondary).frame(width: 3) }
        case .list(let list):
            VStack(alignment: .leading, spacing: list.isTight ? 3 : 10) {
                ForEach(list.items.enumerated(), id: \.element.id) { index, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        if let task = item.task {
                            Image(systemName: task == .checked ? "checkmark.square" : "square")
                                .accessibilityLabel(task == .checked ? "Checked" : "Unchecked")
                        } else {
                            Text(verbatim: list.isOrdered ? "\(list.start + index)." : "•")
                        }
                        MarkdownBlocks(blocks: item.blocks)
                    }
                }
            }
        case .codeBlock(let code):
            MarkdownCodeView(code: code)
        case .table(let table):
            ScrollView(.horizontal) {
                Grid(horizontalSpacing: 16, verticalSpacing: 6) {
                    tableRow(table.header, in: table).bold()
                    Divider().gridCellUnsizedAxes(.horizontal)
                    ForEach(table.rows.indices, id: \.self) { index in
                        tableRow(table.rows[index], in: table)
                    }
                }
            }
        case .thematicBreak:
            Divider()
        case .mathBlock(let formula), .html(let formula):
            Text(verbatim: formula).monospaced()
        case .details(let details):
            MarkdownDisclosure(details: details)
        }
    }

    private func tableRow(_ cells: [MarkdownTable.Cell], in table: MarkdownTable) -> some View {
        GridRow {
            ForEach(cells.indices, id: \.self) { index in
                let alignment = table.alignments.indices.contains(index) ? table.alignments[index] : nil
                Text(MarkdownText.inline(cells[index].content))
                    .gridColumnAlignment(alignment == .right ? .trailing : alignment == .center ? .center : .leading)
            }
        }
    }

    private func headingFont(_ level: Int) -> Font {
        switch level {
        case 1: .title
        case 2: .title2
        case 3: .title3
        case 4: .headline
        default: .subheadline.bold()
        }
    }
}
