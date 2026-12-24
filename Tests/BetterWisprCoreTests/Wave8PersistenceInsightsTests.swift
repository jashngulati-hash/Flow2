import Foundation
import Testing
@testable import BetterWisprCore

// Chile, Lebanon, Cuba and Paraguay start daylight saving time at midnight, so that day begins at 01:00.
private func santiago() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "America/Santiago"))
    return calendar
}

private func local(_ calendar: Calendar, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
    try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)))
}

private func spoken(_ words: String, at date: Date) -> Transcript {
    Transcript(createdAt: date, text: words, rawText: words, duration: 1, modelName: "test", language: "en")
}

@Test func activityKeepsDayBucketsAfterADayThatStartsAtOneAM() throws {
    let calendar = try santiago()
    // 2026-09-06 has no midnight in Santiago; dictate one word on Sept 3 and two words every day after.
    let history = try (3...8).map { day in spoken(day == 3 ? "one" : "one two", at: try local(calendar, 9, day, 12)) }
    let insights = UsageInsights(history, period: .week, calendar: calendar, now: try local(calendar, 9, 8, 18))

    let dayStarts = try (2...8).map { calendar.startOfDay(for: try local(calendar, 9, $0, 12)) }
    #expect(insights.activity.map(\.start) == dayStarts)
    #expect(insights.activity.map(\.words) == [0, 1, 2, 2, 2, 2, 2])
    #expect(insights.activity.map(\.words).reduce(0, +) == insights.current.words)
}

@Test func streaksRunThroughADayThatStartsAtOneAM() throws {
    let calendar = try santiago()
    let history = try (1...8).map { spoken("word", at: try local(calendar, 9, $0, 12)) }
    let insights = UsageInsights(history, calendar: calendar, now: try local(calendar, 9, 8, 18))
    #expect(insights.currentStreak == 8)
    #expect(insights.longestStreak == 8)
}

@Test func aWeekEndingOnADayThatStartsAtOneAMStillStartsAtMidnight() throws {
    let calendar = try santiago()
    let justAfterMidnight = spoken("counted", at: try local(calendar, 8, 31, 0, 30))
    let insights = UsageInsights([justAfterMidnight], period: .week, calendar: calendar, now: try local(calendar, 9, 6, 12))
    #expect(insights.start == calendar.startOfDay(for: justAfterMidnight.createdAt))
    #expect(insights.current.dictations == 1)
    #expect(insights.previous?.dictations == 0)
}
