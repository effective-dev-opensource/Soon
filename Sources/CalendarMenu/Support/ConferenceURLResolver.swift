import EventKit
import Foundation

enum ConferenceURLResolver {
    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    static func resolve(from event: EKEvent) -> (url: URL, service: ConferenceService)? {
        let candidates = (links(in: event.notes) + links(in: event.location) + [event.url]).compactMap(\.self)

        let matches = candidates.compactMap(resolveService(for:))
        return matches.first { $0.service != .generic } ?? matches.first
    }

    private static func links(in text: String?) -> [URL] {
        guard let text, !text.isEmpty else {
            return []
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)

        return detector?.matches(in: text, options: [], range: range).compactMap(\.url) ?? []
    }

    static func resolveService(for url: URL) -> (url: URL, service: ConferenceService)? {
        guard let scheme = url.scheme?.lowercased(), ["https", "http"].contains(scheme),
              let host = url.host?.lowercased(), !host.isEmpty else { return nil }
        func matches(_ domain: String) -> Bool {
            host == domain || host.hasSuffix("." + domain)
        }
        let absoluteString = url.absoluteString.lowercased()

        if matches("telemost.360.yandex.ru") {
            return (url, .telemost)
        }
        if matches("zoom.us") {
            return (url, .zoom)
        }
        if matches("meet.google.com") {
            return (url, .googleMeet)
        }
        if matches("teams.microsoft.com") {
            return (url, .microsoftTeams)
        }
        if matches("facetime.apple.com") {
            return (url, .faceTime)
        }
        if matches("webex.com") {
            return (url, .webex)
        }
        if absoluteString.contains("join") || absoluteString.contains("meeting") || absoluteString.contains("conference") {
            return (url, .generic)
        }

        return nil
    }
}
