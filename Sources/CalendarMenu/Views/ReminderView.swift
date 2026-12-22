import SwiftUI

struct ReminderView: View {
    let event: CalendarEvent
    let width: CGFloat
    let join: () -> Void
    let dismiss: () -> Void
    var canJoin: Bool { event.conferenceURL != nil }
    var dismissTitle: String { canJoin ? "Cancel" : "Okay" }
    var includeButtons = false

    static let gap: CGFloat = 9
    static let bottom: CGFloat = 12

    var joinButton: some View {
        Button(action: join) {
            HStack(spacing: 7) {
                Image(systemName: "video.fill")
                Text(event.conferenceService?.joinTitle ?? "Join")
            }
            .padding(.horizontal, 18)
        }
        .buttonStyle(ReminderButtonStyle(primary: true))
        .accessibilityLabel(event.conferenceService?.joinTitle ?? "Join")
    }

    var dismissButton: some View {
        Button(dismissTitle, action: dismiss)
            .buttonStyle(ReminderButtonStyle(primary: !canJoin))
            .accessibilityLabel(dismissTitle)
            .help("Dismiss reminder")
    }

    static func countdown(seconds: Int) -> String {
        if seconds >= 55 { return "Starts in a minute" }
        if seconds == 1 { return "Starts in 1 second" }
        return "Starts in \(seconds) seconds"
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: MenuText.singleLine(event.displayTitle))
                .font(.system(size: 20, weight: .semibold))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = max(1, Int(ceil(event.startDate.timeIntervalSince(context.date))))
                Text(verbatim: Self.countdown(seconds: seconds))
                    .monospacedDigit()
            }
            .font(.system(size: 14))
            .foregroundStyle(.white.opacity(0.8))
            .padding(.top, 3)
            HStack(spacing: Self.gap) {
                if canJoin { joinButton }
                dismissButton
            }
            .opacity(includeButtons ? 1 : 0)
            .accessibilityHidden(true)
            .padding(.top, 17)
        }
        .foregroundStyle(.white)
        .frame(width: width)
        .padding(.top, 15)
        .padding(.bottom, Self.bottom)
        .environment(\.colorScheme, .dark)
    }
}

private struct ReminderButtonStyle: ButtonStyle {
    let primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .environment(\.colorScheme, .dark)
            .font(.system(size: 14, weight: primary ? .semibold : .regular))
            .foregroundStyle(primary ? Color.black : .white)
            .frame(minWidth: primary ? 128 : 93, minHeight: 35)
            .background(.white.opacity(primary ? 1 : 0.2), in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
