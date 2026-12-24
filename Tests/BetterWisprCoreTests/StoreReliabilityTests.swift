import Foundation
import Testing
@testable import BetterWisprCore

@Test func meetingStoreLoadsADuplicatedMeetingOnceFromItsOwnFile() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = MeetingStore(directory: directory)
    var meeting = Meeting(title: "Old title", modelName: "Whisper", language: "en")
    try store.save(meeting)
    // A Finder duplicate sorts before the original; a restored backup sorts after it.
    let finderCopy = directory.appendingPathComponent("\(meeting.id.uuidString) copy.json")
    let backup = directory.appendingPathComponent("zz-backup.json")
    try FileManager.default.copyItem(at: store.url(for: meeting.id), to: finderCopy)
    try FileManager.default.copyItem(at: store.url(for: meeting.id), to: backup)
    meeting.title = "Edited title"
    try store.save(meeting)

    let loaded = store.load()
    #expect(loaded.meetings.map(\.title) == ["Edited title"])
    #expect(loaded.unreadable.map(\.lastPathComponent) == [finderCopy.lastPathComponent, backup.lastPathComponent])
    // The copies are reported, never removed.
    #expect(FileManager.default.fileExists(atPath: finderCopy.path))
    #expect(FileManager.default.fileExists(atPath: backup.path))
}

@Test func meetingStoreKeepsOneCopyWhenNoFileIsNamedAfterTheMeeting() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = MeetingStore(directory: directory)
    let meeting = Meeting(title: "Plan", modelName: "Whisper", language: "en")
    try store.save(meeting)
    let original = store.url(for: meeting.id)
    try FileManager.default.copyItem(at: original, to: directory.appendingPathComponent("a.json"))
    try FileManager.default.moveItem(at: original, to: directory.appendingPathComponent("b.json"))

    let loaded = store.load()
    #expect(loaded.meetings.map(\.id) == [meeting.id])
    #expect(loaded.unreadable.map(\.lastPathComponent) == ["b.json"])
}
