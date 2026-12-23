import XCTest
@testable import Beep

final class MarkdownBodyParserTests: XCTestCase {
    func testParsesParagraphsAndLists() {
        let source = """
        First line
        Second line

        - Alpha
        * Beta

        1. Step one
        2. Step two
        """

        let blocks = MarkdownBodyParser.parseBlocks(source)
        XCTAssertEqual(blocks, [
            .paragraph("First line\nSecond line"),
            .unorderedList(["Alpha", "Beta"]),
            .orderedList([
                .init(number: 1, text: "Step one"),
                .init(number: 2, text: "Step two"),
            ]),
        ])
    }

    func testInlineMarkdownLinksAndBareURLs() {
        let rendered = MarkdownBodyParser.inlineAttributedString(
            "Read **notes** at [changelog](https://example.com/log) or https://beep.yuler.cc/status"
        )

        let links = rendered.runs.compactMap { run -> (String, URL)? in
            guard let url = run.link else { return nil }
            let text = String(rendered[run.range].characters)
            return (text, url)
        }

        XCTAssertEqual(links.count, 2)
        XCTAssertEqual(links[0].0, "changelog")
        XCTAssertEqual(links[0].1.absoluteString, "https://example.com/log")
        XCTAssertEqual(links[1].0, "https://beep.yuler.cc/status")
        XCTAssertEqual(links[1].1.absoluteString, "https://beep.yuler.cc/status")
    }

    func testDecodesBodyMarkdownAndFallsBackToPlaintext() throws {
        let json = """
        {
          "has_more": false, "after": "watermark",
          "deliveries": [
            {
              "id": "d1",
              "status": "succeeded",
              "title": "With Markdown",
              "body": "Open docs",
              "body_markdown": "Open [docs](https://example.com/docs)"
            },
            {
              "id": "d2",
              "status": "succeeded",
              "title": "Plain only",
              "body": "Visit https://example.com"
            }
          ]
        }
        """

        let response = try JSONDecoder().decode(InboxResponse.self, from: Data(json.utf8))
        let entries = Inbox.entries(response.deliveries, state: nil)
        let byID = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })

        XCTAssertEqual(byID["d1"]?.displayBody, "Open docs")
        XCTAssertEqual(byID["d1"]?.detailBody, "Open [docs](https://example.com/docs)")
        XCTAssertEqual(byID["d2"]?.displayBody, "Visit https://example.com")
        XCTAssertEqual(byID["d2"]?.detailBody, "Visit https://example.com")
    }

    @MainActor
    func testLocalDataStorePersistsBodyMarkdown() {
        let store = LocalDataStore(inMemory: true)
        let item = DeliveryItem(
            id: "d-md",
            status: "succeeded",
            createdAt: "2026-12-19T00:00:00Z",
            expiresAt: nil,
            event: "beep.fired",
            title: "Release",
            body: "See notes",
            bodyMarkdown: "See [notes](https://example.com)",
            beepId: "b1",
            url: "/john/beeps/b1"
        )

        store.upsertDeliveries([item])
        let loaded = store.loadDeliveries().first { $0.id == "d-md" }
        XCTAssertEqual(loaded?.bodyMarkdown, "See [notes](https://example.com)")
    }
}
