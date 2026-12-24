import Foundation
import Testing
@testable import BetterWisprCore

@Test func attendeeFilterTreatsCaseAndSpacingVariantsAsOnePerson() {
    var a = Meeting(title: "A", modelName: "m", language: "en"); a.attendees = ["Ana@Example.com"]
    var b = Meeting(title: "B", modelName: "m", language: "en"); b.attendees = [" ana@example.com ", "Debra"]
    var c = Meeting(title: "C", modelName: "m", language: "en"); c.attendees = ["  ", "debra"]

    #expect(MeetingFilter.attendees(in: [a, b, c]) == ["Ana@Example.com", "Debra"])
    for picked in MeetingFilter.attendees(in: [a, b, c]) {
        #expect(!MeetingFilter(attendee: picked).apply(to: [a, b, c]).isEmpty)
    }
    #expect(MeetingFilter(attendee: "Ana@Example.com").apply(to: [a, b, c]).map(\.title) == ["A", "B"])
    #expect(MeetingFilter(attendee: "Debra").apply(to: [a, b, c]).map(\.title) == ["B", "C"])
    #expect(MeetingFilter(attendee: "Dana").apply(to: [a, b, c]).isEmpty)
}
