import Foundation
import Testing
@testable import BetterWisprCore

@Test func notesWriterStripsListMarkersModelsPutInFrontOfEntries() async throws {
    let model = ScriptedNotesModel(drafts: [NotesDraft(
        title: "Launch", overview: "We planned the launch.",
        keyPoints: ["- Ship Friday", "• Budget is fixed", "-5 degrees at the venue"],
        decisions: ["1. Ship on Friday", "2) Keep the price"],
        actionItems: ["- [ ] Priya sends the deck by Thursday", "[x] Book the room", "* Me: email the vendor", "- None"])])
    let notes = try await NotesWriter.write(parts: ["Me: Ship it."], notes: "", model: model) { _, _ in }

    #expect(notes.summary.keyPoints == ["Ship Friday", "Budget is fixed", "-5 degrees at the venue"])
    #expect(notes.summary.decisions == ["Ship on Friday", "Keep the price"])
    #expect(notes.summary.actionItems.map(\.text) == ["Priya sends the deck by Thursday", "Book the room", "Me: email the vendor"])
    #expect(notes.summary.actionItems.allSatisfy { !$0.isDone })
}

@Test func notesWriterKeepsOneCopyOfAFollowUpEveryPartOfALongMeetingRepeats() async throws {
    let draft = NotesDraft(title: "Long meeting", overview: "Part.", keyPoints: ["Budget is fixed"],
                           decisions: ["Ship on Friday"], actionItems: ["Priya sends the deck by Thursday"])
    let repeated = NotesDraft(title: "Ignored", overview: "Part.", keyPoints: ["budget is fixed."],
                              decisions: ["Ship  on Friday."], actionItems: ["- priya sends the deck by thursday.", "Me: book the room"])
    let model = ScriptedNotesModel(drafts: [draft, repeated])
    let notes = try await NotesWriter.write(parts: [String(repeating: "a", count: 6000), "Last decision"], notes: "", model: model) { _, _ in }

    #expect(await model.draftCount >= 2)
    #expect(notes.title == "Long meeting")
    #expect(notes.summary.keyPoints == ["Budget is fixed"])
    #expect(notes.summary.decisions == ["Ship on Friday"])
    #expect(notes.summary.actionItems.map(\.text) == ["Priya sends the deck by Thursday", "Me: book the room"])
}

@Test func notesWriterKeepsFollowUpsThatOnlyLookAlike() async throws {
    let model = ScriptedNotesModel(drafts: [NotesDraft(
        title: "Ops", overview: "Ops review.", keyPoints: [], decisions: [],
        actionItems: ["Send the deck Monday", "Send the deck Tuesday", "No-fly list review by Kim", "Nonessential travel freeze, Kim confirms"])])
    let notes = try await NotesWriter.write(parts: ["Me: Ship it."], notes: "", model: model) { _, _ in }

    #expect(notes.summary.actionItems.map(\.text) == ["Send the deck Monday", "Send the deck Tuesday", "No-fly list review by Kim", "Nonessential travel freeze, Kim confirms"])
}

@Test func notesWriterKeepsAnEmptySummaryWhenTheModelOnlyWritesPlaceholders() async throws {
    let model = ScriptedNotesModel(drafts: [NotesDraft(
        title: "Chat", overview: "A short catch-up.", keyPoints: ["  ", "- "],
        decisions: ["None.", "- N/A", "No decisions were made"], actionItems: ["1. No action items", "[ ] ", "Nothing."])])
    let notes = try await NotesWriter.write(parts: ["Me: Hi."], notes: "", model: model) { _, _ in }

    #expect(notes.summary.keyPoints.isEmpty)
    #expect(notes.summary.decisions.isEmpty)
    #expect(notes.summary.actionItems.isEmpty)
    #expect(notes.summary.overview == "A short catch-up.")
}

/// Copies every condense request back so long transcripts stay long, and returns its drafts in order.
private actor ScriptedNotesModel: NotesLanguageModel {
    let drafts: [NotesDraft]
    private(set) var draftCount = 0

    init(drafts: [NotesDraft]) { self.drafts = drafts }

    func respond(to prompt: String) -> String {
        prompt.components(separatedBy: "\n\n").dropFirst().joined(separator: "\n\n")
    }

    func draft(_ prompt: String) -> NotesDraft {
        defer { draftCount += 1 }
        return drafts[min(draftCount, drafts.count - 1)]
    }
}
