import XCTest
@testable import Beep

final class InboxSyncTests: XCTestCase {
    func testHistoryKeepsWatermarkAndThenSwitchesToIncremental() throws {
        var cursor = InboxCursor()
        let data = Data(#"{"deliveries":[],"before":"old","after":"watermark","has_more":true}"#.utf8)
        XCTAssertTrue(try cursor.advance(JSONDecoder().decode(InboxResponse.self, from: data)))
        XCTAssertEqual(cursor.query, "&before=old")
        XCTAssertTrue(try cursor.advance(InboxResponse(deliveries: [], before: nil, after: nil, hasMore: false)))
        XCTAssertEqual(cursor.query, "&after=watermark")
        XCTAssertFalse(try cursor.advance(InboxResponse(deliveries: [], before: nil, after: "new", hasMore: false)))
        XCTAssertEqual(cursor.query, "&after=new")
    }

    @MainActor
    func testPushDuringRefreshForcesAnotherPass() async {
        let sync = InboxSync()
        var passes = 0
        var started = false
        let first = Task {
            await sync.run(force: false) {
                passes += 1
                while !started { await Task.yield() }
            }
        }
        while passes == 0 { await Task.yield() }
        started = true
        await sync.run(force: true) { XCTFail("Expected coalescing") }
        await first.value
        XCTAssertEqual(passes, 2)
    }
}
