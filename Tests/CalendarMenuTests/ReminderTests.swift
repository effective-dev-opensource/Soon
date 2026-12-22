import XCTest
@testable import CalendarMenu

final class ReminderTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 2_000_000_000)

    private func event(_ id: String, seconds: Double = 60, allDay: Bool = false, link: Bool = true) -> CalendarEvent {
        CalendarEvent(id: id, title: "Team", startDate: now.addingTimeInterval(seconds),
                      endDate: now.addingTimeInterval(seconds + 1800), calendarTitle: "Test",
                      color: .fallback, isAllDay: allDay, location: nil,
                      conferenceURL: link ? URL(string: "https://example.invalid") : nil,
                      conferenceService: link ? .zoom : nil)
    }

    func testOneMinuteWindow() {
        let meeting = event("A")
        var schedule = ReminderSchedule()
        XCTAssertEqual(ReminderSchedule.fireDate(for: meeting), now)
        XCTAssertEqual(schedule.next(in: [meeting], now: now.addingTimeInterval(59)), meeting)
        XCTAssertNil(schedule.next(in: [meeting], now: meeting.startDate))
        XCTAssertNil(schedule.next(in: [event("B", allDay: true), event("C", allDay: true, link: false)], now: now))
    }

    @MainActor
    func testWithoutLink() {
        let meeting = event("Offline", link: false)
        var schedule = ReminderSchedule()
        XCTAssertEqual(schedule.next(in: [meeting], now: now), meeting)
        let offline = ReminderView(event: meeting, width: 460, join: {}, dismiss: {})
        XCTAssertFalse(offline.canJoin)
        XCTAssertEqual(offline.dismissTitle, "Okay")
        schedule.dismiss(meeting)
        XCTAssertNil(schedule.next(in: [meeting], now: now))
        let online = ReminderView(event: event("Zoom"), width: 460, join: {}, dismiss: {})
        XCTAssertTrue(online.canJoin)
        XCTAssertEqual(online.dismissTitle, "Cancel")
        XCTAssertEqual(ReminderView.countdown(seconds: 60), "Starts in a minute")
        XCTAssertEqual(ReminderView.countdown(seconds: 30), "Starts in 30 seconds")
        XCTAssertEqual(ReminderView.countdown(seconds: 1), "Starts in 1 second")
    }

    func testCancelSurvivesRefreshAndAllowsOtherMeetings() {
        let a = event("A"), b = event("B")
        var schedule = ReminderSchedule()
        schedule.dismiss(a)
        XCTAssertNil(schedule.next(in: [a], now: now))
        XCTAssertEqual(schedule.next(in: [a, b], now: now), b)
        let moved = event("A", seconds: 300)
        XCTAssertEqual(schedule.next(in: [moved], now: now), moved)
    }

    func testDisplayGeometry() {
        for width: CGFloat in [1024, 1280, 1440, 1512, 1728, 1920, 2560, 3440] {
            let screen = CGRect(x: -width, y: 200, width: width, height: 900)
            let flat = ReminderPlacement(frame: screen, safeTop: 0, menuHeight: 24, left: nil, right: nil)
            XCTAssertEqual(flat.center, screen.midX)
            XCTAssertEqual(flat.top, 1076)
            let notch = ReminderPlacement(frame: screen, safeTop: 32, menuHeight: 24,
                left: CGRect(x: screen.minX, y: 1068, width: width / 2 - 92, height: 32),
                right: CGRect(x: screen.midX + 92, y: 1068, width: width / 2 - 92, height: 32))
            XCTAssertEqual(notch.center, screen.midX)
            XCTAssertEqual(notch.top, 1068)
            XCTAssertLessThan(notch.width, width)
        }
    }
}
