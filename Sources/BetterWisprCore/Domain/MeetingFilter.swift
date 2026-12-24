import Foundation

public struct MeetingFilter: Equatable, Sendable {
    /// Days back from today, counting today as the first; nil for any date.
    public var days: Int?
    public var attendee: String?

    public init(days: Int? = nil, attendee: String? = nil) {
        self.days = days
        self.attendee = attendee
    }

    public func apply(to meetings: [Meeting], calendar: Calendar = .current, now: Date = .now) -> [Meeting] {
        let start = days.flatMap { calendar.date(byAdding: .day, value: 1 - $0, to: calendar.startOfDay(for: now)) }
        let key = attendee.map(Meeting.nameKey)
        return meetings.filter { meeting in
            (start.map { meeting.createdAt >= $0 } ?? true)
                && (key.map { key in meeting.attendees?.contains { Meeting.nameKey($0) == key } == true } ?? true)
        }
    }

    /// Every Calendar invitee across `meetings` once, in Finder's name order. Spellings that differ only in case
    /// or surrounding spaces count as one invitee, shown trimmed as first seen.
    public static func attendees(in meetings: [Meeting]) -> [String] {
        var seen = Set<String>()
        return meetings.flatMap { $0.attendees ?? [] }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert(Meeting.nameKey($0)).inserted }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
