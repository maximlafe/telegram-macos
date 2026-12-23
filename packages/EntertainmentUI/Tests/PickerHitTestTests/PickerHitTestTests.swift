import XCTest
import PickerHitTest

final class PickerHitTestTests: XCTestCase {
    private typealias Frame = (x: Range<Double>, y: Range<Double>)

    private struct Cell {
        let key: String?
        var frame: Frame = (0..<20, 0..<20)
        var children: [Cell] = []
    }

    private func hit(_ cells: [Cell], x: Double = 10, y: Double = 5, prefix: String? = nil, resolve: (String) -> String? = { $0 }) -> String? {
        let visible: Frame = (5..<30, 0..<20)
        return pickerHit(visible: visible, root: Cell(key: nil, children: cells), cellPrefix: prefix, mediaKey: \.key,
                         frame: \.frame, contains: { $0.x.contains(x) && $0.y.contains(y) }, children: \.children, resolve: resolve)
    }

    func testClippingSkipsTheTree() {
        func root() -> Cell {
            XCTFail("The point is outside the viewport")
            return Cell(key: nil)
        }
        XCTAssertNil(pickerHit(visible: (0..<10, 0..<10) as Frame, root: root(), cellPrefix: nil, mediaKey: \.key,
                               frame: \.frame, contains: { _ in false }, children: \.children, resolve: { $0 }))
    }

    func testClippingAndEmptyTree() {
        let cells = [Cell(key: "gif")]
        XCTAssertNil(hit([]))
        XCTAssertNil(hit(cells, x: 4))
        XCTAssertEqual(hit(cells, x: 5), "gif")
        XCTAssertNil(hit(cells, x: 20))
    }

    func testFirstResolvedSiblingWinsWithoutSearchingInsideAMatchingCell() {
        let cells = [Cell(key: "missing", children: [Cell(key: "inner")]), Cell(key: "emoji"), Cell(key: "pack")]
        XCTAssertEqual(hit(cells), "missing")
        var tried: [String] = []
        let result = hit(cells) { key in
            tried.append(key)
            return key == "missing" ? nil : key
        }
        XCTAssertEqual(result, "emoji")
        XCTAssertEqual(tried, ["missing", "emoji"])
    }

    func testSharedEdgeBelongsToTheNextCellAndTheViewportClipsItsBottom() {
        let upper = Cell(key: "upper", frame: (5..<25, 0..<10.5))
        let lower = Cell(key: "lower", frame: (5..<25, 10.5..<25.5))
        XCTAssertEqual(hit([upper, lower], y: 10.25), "upper")
        XCTAssertEqual(hit([upper, lower], y: 10.5), "lower")
        XCTAssertNil(hit([upper, lower], y: 20))
    }

    func testMissedCellPassesToItsChildrenAndLaterSiblings() {
        let right: Frame = (20..<30, 0..<20)
        let missed = Cell(key: "left", children: [Cell(key: "child", frame: right)])
        XCTAssertEqual(hit([missed], x: 25), "child")
        XCTAssertEqual(hit([Cell(key: "left"), Cell(key: "right", frame: right)], x: 25), "right")
    }

    func testGridRequiresACellKeyAndStopsBeforeFileLookup() {
        let header = Cell(key: "stickerPanel:h:1", children: [Cell(key: "stickerPanel:c:2")])
        XCTAssertNil(hit([Cell(key: "other:c:1")], prefix: "stickerPanel:c:"))
        XCTAssertEqual(hit([header, Cell(key: "stickerPanel:c:3")], prefix: "stickerPanel:c:"), "stickerPanel:c:2")
    }

    func testAxisLockHoldsFromTheFirstMovementUntilTheGestureEnds() {
        var lock = PickerAxisLock()
        func swallows(_ dx: Double, _ dy: Double, starts: Bool = false, ends: Bool = false) -> Bool {
            lock.swallows(dx: dx, dy: dy, starts: starts, ends: ends)
        }
        XCTAssertFalse(swallows(0, 0, starts: true))
        XCTAssertEqual([swallows(20, 2), swallows(1, 20), swallows(0, 0, ends: true), swallows(0, 0)], [true, true, true, false])
        XCTAssertEqual([swallows(2, 20, starts: true), swallows(20, 1), swallows(0, 0, ends: true)], [false, false, false])
        XCTAssertEqual([swallows(20, 1, starts: true), swallows(1, 20, starts: true), swallows(5, 5, starts: true)], [true, false, false])
    }
}
