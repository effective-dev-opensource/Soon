import AppKit
import XCTest
@testable import CalendarMenu

final class MenuTests: XCTestCase {
    func testNativeMenuWidths() throws {
        for title in ["W", "👩🏽‍💻", "Ж\n\tШ", "规划", "Проект  "] {
            let long = String(repeating: title, count: 200)
            let suffix = " · in 12 d 23 h"
            let row = MenuText.row(title: long, location: long, prefix: "Next: ", suffix: suffix)
            let status = MenuText.status(title: long, countdown: "in 12 d 23 h")
            let second = try XCTUnwrap(row.continuation)
            XCTAssertEqual(String(row.attributedTitle.characters), row.title + "\n" + second)
            XCTAssertEqual(row.attributedTitle.runs.count, 1)
            XCTAssertFalse(row.title.contains("…"))
            XCTAssertLessThanOrEqual((row.title as NSString).size(withAttributes: [.font: MenuText.menuFont]).width, MenuText.rowWidth)
            for (value, font, limit) in [(second, MenuText.menuFont, MenuText.rowWidth),
                                         (status, MenuText.statusFont, MenuText.statusWidth)] {
                XCTAssertTrue(value.hasSuffix(suffix))
                XCTAssertTrue(value.contains("…"))
                XCTAssertFalse(value.contains(where: \.isNewline))
                XCTAssertLessThanOrEqual((value as NSString).size(withAttributes: [.font: font]).width, limit)
            }
        }
    }

    func testRoomAndTitle() {
        XCTAssertEqual(MenuText.row(title: "  Команда\n  А ", location: " Офис ", prefix: "12:00 · ").title,
                       "12:00 · Команда А (Офис)")
        XCTAssertEqual(MenuText.row(title: "Sync", location: "  ").title, "Sync")
    }

    func testConferenceHosts() throws {
        func service(_ value: String) throws -> ConferenceService? {
            ConferenceURLResolver.resolveService(for: try XCTUnwrap(URL(string: value)))?.service
        }
        XCTAssertEqual(try service("https://team.zoom.us/j/123"), .zoom)
        XCTAssertEqual(try service("https://meet.google.com/abc"), .googleMeet)
        XCTAssertNil(try service("https://zoom.us.example.org/123"))
        XCTAssertNil(try service("file:///meeting"))
    }

    func testTimeBoundaries() {
        for (seconds, expected) in [(1, "in 1 m"), (61, "in 2 m"), (3599, "in 1 h"),
                                    (3600, "in 1 h"), (3601, "in 1 h 1 m"), (86400, "in 1 d 0 h")] {
            XCTAssertEqual(CalendarStore.countdown(seconds: Double(seconds), compact: true), expected)
        }
    }
}
