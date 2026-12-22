import SwiftUI

struct NativeMenuContentView: View {
    @ObservedObject var store: CalendarStore

    var body: some View {
        Group {
            content

            Divider()

            Button("Apple Calendar", action: store.openCalendarApp)
                .keyboardShortcut("1", modifiers: .command)

            Menu("Settings") {
                Toggle("One-minute reminders", isOn: $store.remindersEnabled)
                Divider()
                Button("Calendar Access...", action: store.openCalendarPrivacySettings)
                    .keyboardShortcut(",", modifiers: .command)
            }

            Divider()

            Button("Quit Soon Completely", action: store.quit)
                .keyboardShortcut("q", modifiers: .command)
        }
        .onAppear {
            store.requestCalendarAccessIfNeeded()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch store.authorizationStatus {
        case .unknown:
            Text("Loading Calendar")
        case .needsPermission:
            Text("Calendar Access Needed")
            Button("Allow Calendar Access", action: store.requestCalendarAccessIfNeeded)
        case .denied:
            Text("Calendar Access Blocked")
            Button("Open Privacy Settings", action: store.openCalendarPrivacySettings)
        case .fullAccess:
            eventItems
        }
    }

    @ViewBuilder
    private var eventItems: some View {
        if store.panelEvents.isEmpty {
            Text("No events today or tomorrow")

            if let nextEvent = store.nextEvent {
                let countdown = store.relativeStartText(for: nextEvent, compact: true)
                let row = MenuText.row(title: nextEvent.displayTitle, location: nextEvent.location,
                                            prefix: "Next: ", suffix: " · " + countdown)
                Text(row.attributedTitle)
            }
        }

        ForEach(store.panelCurrentEvents) { event in
            Text(store.endingText(for: event))
            eventMenuItems(for: event, showsDetails: true)
        }

        if !store.panelUpcomingTodayEvents.isEmpty {
            Text("Upcoming")

            ForEach(store.panelUpcomingTodayEvents) { event in
                eventMenuItems(for: event, showsDetails: event.id == store.panelFeaturedUpcomingEvent?.id)
            }
        }

        if !store.panelAllDayEvents.isEmpty {
            Text("All day")

            ForEach(store.panelAllDayEvents) { event in
                allDayEventMenuItem(for: event)
            }
        }

        if !store.panelUpcomingTomorrowEvents.isEmpty {
            Text("Tomorrow")

            ForEach(store.panelUpcomingTomorrowEvents) { event in
                eventMenuItems(for: event, showsDetails: event.id == store.panelFeaturedUpcomingEvent?.id)
            }
        }
    }

    @ViewBuilder
    private func eventMenuItems(for event: CalendarEvent, showsDetails: Bool) -> some View {
        eventButton(event, prefix: timeText(for: event) + " · ")

        if showsDetails, let conferenceService = event.conferenceService {
            Button(conferenceService.joinTitle, action: { store.joinVideoMeeting(event) })
        }
    }

    private func allDayEventMenuItem(for event: CalendarEvent) -> some View {
        let prefix = Calendar.current.isDateInTomorrow(event.startDate) ? "Tomorrow · " : ""
        return eventButton(event, prefix: prefix)
    }

    private func eventButton(_ event: CalendarEvent, prefix: String) -> some View {
        let row = MenuText.row(title: event.displayTitle, location: event.location, prefix: prefix)
        return Button {
            store.openEventInCalendar(event)
        } label: {
            Text(row.attributedTitle)
        }
    }

    private func timeText(for event: CalendarEvent) -> String {
        let calendar = Calendar.current
        let time = DateFormatters.time.string(from: event.startDate)

        if calendar.isDateInToday(event.startDate) {
            return time
        }
        if calendar.isDateInTomorrow(event.startDate) {
            return time
        }

        return "\(DateFormatters.dayHeader.string(from: event.startDate)) \(time)"
    }
}
