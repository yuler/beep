import Foundation
import SwiftUI

/// Renders Beep Markdown bodies matching the web subset (`p`, `strong`, `em`, `a`, `ul`, `ol`, `li`, hard breaks)
/// plus auto-detected bare `http`/`https` URLs, routing tapped links through `onOpenURL`.
struct MarkdownBodyView: View {
    let source: String
    let onOpenURL: (URL) -> Void

    var body: some View {
        let blocks = MarkdownBodyParser.parseBlocks(source)
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .paragraph(let text):
                    inlineText(text)
                case .unorderedList(let items):
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("•")
                                    .foregroundStyle(BeepTheme.gray)
                                inlineText(item)
                            }
                        }
                    }
                case .orderedList(let items):
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("\(item.number).")
                                    .foregroundStyle(BeepTheme.gray)
                                    .monospacedDigit()
                                inlineText(item.text)
                            }
                        }
                    }
                }
            }
        }
        .font(.system(size: 15))
        .lineSpacing(4)
        .foregroundStyle(BeepTheme.ink)
        .textSelection(.enabled)
        .environment(\.openURL, OpenURLAction { url in
            if url.isWebURL {
                onOpenURL(url)
                return .handled
            }
            return .systemAction
        })
    }

    private func inlineText(_ text: String) -> some View {
        Text(MarkdownBodyParser.inlineAttributedString(text))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum MarkdownBlock: Equatable, Sendable {
    struct OrderedItem: Equatable, Sendable {
        let number: Int
        let text: String
    }

    case paragraph(String)
    case unorderedList([String])
    case orderedList([OrderedItem])
}

enum MarkdownBodyParser {
    private static let linkDetector: NSDataDetector? = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.link.rawValue
    )

    static func parseBlocks(_ source: String) -> [MarkdownBlock] {
        let normalized = source
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.components(separatedBy: "\n")

        var blocks: [MarkdownBlock] = []
        var paragraphLines: [String] = []
        var unorderedItems: [String] = []
        var orderedItems: [MarkdownBlock.OrderedItem] = []

        func flushParagraph() {
            guard !paragraphLines.isEmpty else { return }
            blocks.append(.paragraph(paragraphLines.joined(separator: "\n")))
            paragraphLines.removeAll()
        }

        func flushUnordered() {
            guard !unorderedItems.isEmpty else { return }
            blocks.append(.unorderedList(unorderedItems))
            unorderedItems.removeAll()
        }

        func flushOrdered() {
            guard !orderedItems.isEmpty else { return }
            blocks.append(.orderedList(orderedItems))
            orderedItems.removeAll()
        }

        func flushAll() {
            flushParagraph()
            flushUnordered()
            flushOrdered()
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                flushAll()
                continue
            }

            if let itemText = parseUnorderedItem(trimmed) {
                flushParagraph()
                flushOrdered()
                unorderedItems.append(itemText)
            } else if let ordered = parseOrderedItem(trimmed) {
                flushParagraph()
                flushUnordered()
                orderedItems.append(ordered)
            } else {
                flushUnordered()
                flushOrdered()
                paragraphLines.append(line)
            }
        }

        flushAll()
        return blocks
    }

    /// Parses inline Markdown (`**bold**`, `*italic*`, `[label](url)`) while preserving line breaks,
    /// auto-links bare `http`/`https` URLs, and underlines all links for monochrome clarity.
    static func inlineAttributedString(_ text: String) -> AttributedString {
        var attributed: AttributedString
        do {
            let options = AttributedString.MarkdownParsingOptions(
                interpretedSyntax: .inlineOnlyPreservingWhitespace
            )
            attributed = try AttributedString(markdown: text, options: options)
        } catch {
            attributed = AttributedString(text)
        }

        linkifyBareURLs(in: &attributed)
        styleLinks(in: &attributed)
        return attributed
    }

    private static func parseUnorderedItem(_ line: String) -> String? {
        guard line.count >= 2 else { return nil }
        let first = line.first
        guard first == "-" || first == "*" || first == "+" else { return nil }
        let rest = line.dropFirst()
        guard rest.first == " " || rest.first == "\t" else { return nil }
        return rest.trimmingCharacters(in: .whitespaces)
    }

    private static func parseOrderedItem(_ line: String) -> MarkdownBlock.OrderedItem? {
        var digits = ""
        var index = line.startIndex
        while index < line.endIndex, line[index].isNumber {
            digits.append(line[index])
            index = line.index(after: index)
        }
        guard !digits.isEmpty, let number = Int(digits), index < line.endIndex, line[index] == "." else {
            return nil
        }
        let afterDot = line.index(after: index)
        guard afterDot < line.endIndex, line[afterDot] == " " || line[afterDot] == "\t" else {
            return nil
        }
        let text = String(line[afterDot...]).trimmingCharacters(in: .whitespaces)
        return MarkdownBlock.OrderedItem(number: number, text: text)
    }

    private static func linkifyBareURLs(in attributed: inout AttributedString) {
        guard let detector = linkDetector else { return }
        let plain = String(attributed.characters)
        let nsRange = NSRange(plain.startIndex..<plain.endIndex, in: plain)
        let matches = detector.matches(in: plain, options: [], range: nsRange)

        for match in matches {
            guard let url = match.url, url.isWebURL,
                  let stringRange = Range(match.range, in: plain),
                  let attrRange = Range(stringRange, in: attributed) else {
                continue
            }
            let alreadyLinked = attributed[attrRange].runs.contains { $0.link != nil }
            if !alreadyLinked {
                attributed[attrRange].link = url
            }
        }
    }

    private static func styleLinks(in attributed: inout AttributedString) {
        for run in attributed.runs where run.link != nil {
            attributed[run.range].underlineStyle = .single
        }
    }
}
