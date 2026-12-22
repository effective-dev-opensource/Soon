import AppKit

@MainActor
final class ReminderController: NSObject {
    nonisolated static let isDemo = CommandLine.arguments.contains("--demo-reminder")

    private var schedule = ReminderSchedule()
    private lazy var panel = ReminderPanel()
    private var events: [CalendarEvent] = []
    private var visible: CalendarEvent?
    private var timer: Timer?

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    func update(_ events: [CalendarEvent]) {
        self.events = events
        refresh()
    }

    @objc private func screenChanged() {
        if let visible { present(visible) }
    }

    private func refresh() {
        timer?.invalidate()
        let now = Date()
        let next = schedule.next(in: events, now: now)
        let due = next.flatMap { ReminderSchedule.fireDate(for: $0) <= now ? $0 : nil }
        if let next {
            let boundary = due == nil ? ReminderSchedule.fireDate(for: next) : next.startDate
            let alarm = Timer(fire: boundary, interval: 0, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
            timer = alarm
            RunLoop.main.add(alarm, forMode: .common)
        }
        guard visible != due else { return }
        visible = due
        if let due {
            present(due)
        } else {
            panel.hide {
                if Self.isDemo { NSApp.terminate(nil) }
            }
        }
    }

    private func present(_ event: CalendarEvent) {
        panel.show(event) { [weak self] join in
            guard let self, self.visible == event else { return }
            if join, !Self.isDemo, let url = event.conferenceURL {
                guard NSWorkspace.shared.open(url) else { NSSound.beep(); return }
            }
            self.schedule.dismiss(event)
            self.refresh()
        }
    }

    func runDemo() {
        let start = Date().addingTimeInterval(61)
        let offline = CommandLine.arguments.contains("--no-link")
        update([CalendarEvent(id: "demo", title: "Project meeting", startDate: start,
                              endDate: start.addingTimeInterval(1800), calendarTitle: "Demo",
                              color: .fallback, isAllDay: false, location: nil,
                              conferenceURL: offline ? nil : URL(string: "https://example.invalid/"),
                              conferenceService: offline ? nil : .zoom)])
    }
}
