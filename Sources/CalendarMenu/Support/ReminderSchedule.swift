import Foundation

struct ReminderSchedule {
    private var dismissed: [String: Date] = [:]

    mutating func dismiss(_ event: CalendarEvent) {
        dismissed[event.id] = event.startDate
    }

    mutating func next(in events: [CalendarEvent], now: Date) -> CalendarEvent? {
        dismissed = dismissed.filter { $0.value > now }
        // CalendarStore supplies events sorted by start time.
        return events.first {
            !$0.isAllDay && $0.startDate > now && dismissed[$0.id] != $0.startDate
        }
    }

    static func fireDate(for event: CalendarEvent) -> Date {
        event.startDate.addingTimeInterval(-60)
    }
}
