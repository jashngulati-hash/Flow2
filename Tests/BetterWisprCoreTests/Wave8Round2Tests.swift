import Foundation
import Testing
@testable import BetterWisprCore

// MARK: - Meeting timestamps from corrupt saved data

@Test func segmentTimestampsSurviveStartsOutsideIntRange() {
    func stamp(_ start: TimeInterval) -> String {
        MeetingSegment(speaker: .me, start: start, duration: 1, text: "hi", rawText: "hi").timestamp
    }
    #expect(stamp(.nan) == "00:00")
    #expect(stamp(1e300) == "00:00")
    #expect(stamp(.infinity) == "00:00")
    #expect(stamp(-.infinity) == "00:00")
    #expect(stamp(-5) == "00:00")
    #expect(stamp(61.9) == "01:01")
    #expect(stamp(3_725) == "62:05")
}

@Test func aDecodedMeetingWithAHugeSegmentStartStillFormats() throws {
    let meeting = Meeting(segments: [MeetingSegment(speaker: .them, start: 1e300, duration: 2, text: "Hello", rawText: "Hello")],
                          modelName: "apple", language: "en")
    let decoded = try JSONDecoder().decode(Meeting.self, from: JSONEncoder().encode(meeting))
    #expect(decoded.segments.first?.start == 1e300)
    #expect(decoded.transcript == "[00:00] Them: Hello")
    #expect(decoded.markdown.contains("[00:00] Them: Hello"))
}

// MARK: - Failed dictation age limit and an untrusted clock

private func temporaryFailedStore() -> FailedDictationStore {
    FailedDictationStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathComponent("Failed Dictations"))
}

private func temporaryRecording() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).wav")
    try Data("RIFF".utf8).write(to: url)
    return url
}

@Test func keptAudioOutlivesAClockThatJumpedAheadUntilItIsTrusted() throws {
    let store = temporaryFailedStore()
    let recorded = Date(timeIntervalSince1970: 1_800_000_000)
    let old = try store.keep(try temporaryRecording(), now: recorded)
    let jumped = recorded.addingTimeInterval(FailedDictationStore.maximumAge + 86_400)

    // The retention clock that guards saved dictations distrusts this jump.
    var clock = RetentionClock()
    clock.lastSeen = recorded
    let trusted = clock.observe(jumped, newestDictation: nil)
    #expect(!trusted)

    store.prune(now: jumped, clockIsTrusted: trusted)
    #expect(store.list().map(\.url) == [old])

    let new = try store.keep(try temporaryRecording(), now: jumped, clockIsTrusted: trusted)
    #expect(Set(store.list().map(\.url)) == [old, new])

    // Once the clock is trusted the week limit applies as before.
    store.prune(now: jumped)
    #expect(store.list().map(\.url) == [new])
}
