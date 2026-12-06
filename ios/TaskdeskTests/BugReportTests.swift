import XCTest
@testable import Taskdesk

/// Bug reports (BugReport.swift, docs/bug-reports.md): the app's error log, the screenshot's size, the list's rows.
final class BugReportTests: XCTestCase {
    func testErrorRingKeepsTheLastTen() {
        var ring = ErrorRing()
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        for i in 0 ..< 15 { ring.add("error \(i)", at: t0.addingTimeInterval(Double(i))) }
        XCTAssertEqual(ring.entries.count, ErrorRing.size)
        XCTAssertEqual(ring.entries.first?.message, "error 5")
        XCTAssertEqual(ring.entries.last?.message, "error 14")
        XCTAssertTrue(ring.lines.last?.hasSuffix(" error 14") == true)
    }

    func testErrorRingOneLineAndShort() {
        var ring = ErrorRing()
        ring.add("first\nsecond\r\nthird", at: Date())
        XCTAssertEqual(ring.entries.last?.message, "first second third")
        ring.add(String(repeating: "x", count: 1000), at: Date())
        XCTAssertEqual(ring.entries.last?.message.count, ErrorRing.maxLength + 1)
        ring.add("   ", at: Date())
        XCTAssertEqual(ring.entries.count, 2)
    }

    func testErrorRingSameMessageCountsOnce() {
        var ring = ErrorRing()
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        ring.add("GET /api/tasks: offline", at: t0)
        ring.add("GET /api/tasks: offline", at: t0.addingTimeInterval(5))
        XCTAssertEqual(ring.entries.count, 1)
        XCTAssertEqual(ring.entries[0].at, t0.addingTimeInterval(5))
        ring.add("POST /api/x: 500", at: t0)
        ring.add("GET /api/tasks: offline", at: t0)
        XCTAssertEqual(ring.entries.count, 3)
    }

    func testScreenshotScale() {
        // A phone: 402 × 874 points at 3x is 2622 px tall, so it renders smaller.
        let s = Screenshot.scale(for: CGSize(width: 402, height: 874), screenScale: 3)
        XCTAssertEqual(874 * s, 2000, accuracy: 0.001)
        XCTAssertLessThan(s, 3)
        // Small enough already: the screen's own scale.
        XCTAssertEqual(Screenshot.scale(for: CGSize(width: 320, height: 568), screenScale: 2), 2)
        XCTAssertEqual(Screenshot.scale(for: .zero, screenScale: 3), 3)
    }

    func testReportRowsDecode() throws {
        let json = #"{"sending":true,"offers":false,"reports":[{"id":"r_1","at":1800000000000,"kind":"bug","source":"error","status":"sent","text":"","summary":"Tool failed","task":null},{"id":"r_2","at":1800000000000,"kind":"idea","source":"manual","status":"kept","text":"Dark mode","summary":null,"task":"t_1"}]}"#
        let page = try JSONDecoder().decode(BugReportsPage.self, from: Data(json.utf8))
        XCTAssertFalse(page.offers)
        XCTAssertEqual(page.reports.map(\.title), ["Tool failed", "Dark mode"])
        XCTAssertEqual(page.reports.map(\.statusText), ["Sent", "Kept, sent later"])
    }

    func testBugProposalDecodes() throws {
        let json = #"{"id":"e1","at":1,"kind":"ask","question":"Report this error to the Taskdesk team?","options":[{"label":"Send report","reply":"bug-send"}],"proposal":{"kind":"bug","report":"r_9"}}"#
        let e = try JSONDecoder().decode(ChatEvent.self, from: Data(json.utf8))
        XCTAssertEqual(e.proposal?.kind, "bug")
        XCTAssertEqual(e.proposal?.report, "r_9")
    }
}
