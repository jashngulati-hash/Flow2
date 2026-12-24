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
    // The copies are readable, so they aren't reported as unreadable, and they're never removed.
    #expect(loaded.unreadable.isEmpty)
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
    #expect(loaded.unreadable.isEmpty)
    #expect(FileManager.default.fileExists(atPath: directory.appendingPathComponent("b.json").path))
}

/// Asserts the error is the "update BetterWispr" one, not a decoding failure that reads as a corrupt file.
private func expectUnsupported(_ version: Int, _ load: () throws -> Void) {
    do {
        try load()
        Issue.record("Expected version \(version) to be reported as unsupported")
    } catch StoreError.unsupportedVersion(let found) {
        #expect(found == version)
    } catch {
        Issue.record("Expected an unsupported version, got \(error)")
    }
}

@Test func newerFilesWithAnotherLayoutAskForAnUpdateAndStayUntouched() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let newer = Data(#"{"version": 3, "renamedEverything": {}}"#.utf8)

    let workspace = LocalStore(directory: folder)
    try newer.write(to: workspace.stateURL)
    expectUnsupported(3) { _ = try workspace.load() }

    let ask = AllMeetingsAskStore(url: folder.appendingPathComponent("ask.json"))
    try newer.write(to: ask.url)
    expectUnsupported(3) { _ = try ask.load() }

    let styles = StyleExampleStore(url: folder.appendingPathComponent("styles.json"))
    try newer.write(to: styles.url)
    expectUnsupported(3) { _ = try styles.load() }

    let voices = VoiceStore(url: folder.appendingPathComponent("voices.json"))
    try newer.write(to: voices.url)
    expectUnsupported(3) { _ = try voices.load() }

    for url in [workspace.stateURL, ask.url, styles.url, voices.url] {
        #expect(try Data(contentsOf: url) == newer)
    }
}

@Test func aCorruptCurrentFileIsStillReportedAsUnreadableRatherThanNewer() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let workspace = LocalStore(directory: folder)
    for corrupt in [#"{"version": 1, "history": "#, #"{"version": "2"}"#, "not json"] {
        try Data(corrupt.utf8).write(to: workspace.stateURL)
        #expect(throws: DecodingError.self) { try workspace.load() }
    }
}
