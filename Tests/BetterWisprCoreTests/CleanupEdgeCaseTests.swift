import Foundation
import Testing
@testable import BetterWisprCore

@Test func cleanerDropsDrawnOutFillers() {
    #expect(TranscriptCleaner.clean("Ummm, so ship it", language: "en") == "So ship it")
    #expect(TranscriptCleaner.clean("We should uhhh wait", language: "en") == "We should wait")
    #expect(TranscriptCleaner.clean("Hmmm, maybe Friday.", language: "en") == "Maybe Friday.")
    #expect(TranscriptCleaner.clean("Ermm the build is green", language: "en") == "The build is green")
    #expect(TranscriptCleaner.clean("It costs, uhm, ten dollars", language: "en") == "It costs, ten dollars")
}

@Test func cleanerDropsFillersCutOffWithAHyphen() {
    #expect(TranscriptCleaner.clean("We need to uh- ship it", language: "en") == "We need to ship it")
    #expect(TranscriptCleaner.clean("um- I think so", language: "en") == "I think so")
}

@Test func cleanerKeepsWordsThatOnlyLookLikeFillers() {
    #expect(TranscriptCleaner.clean("To err is human", language: "en") == "To err is human")
    #expect(TranscriptCleaner.clean("Mmm-hmm, that works", language: "en") == "Mmm-hmm, that works")
    #expect(TranscriptCleaner.clean("Uh-huh, send it", language: "en") == "Uh-huh, send it")
    #expect(TranscriptCleaner.clean("The hum of the engine", language: "en") == "The hum of the engine")
    #expect(TranscriptCleaner.clean("I like it, like, a lot", language: "en") == "I like it, like, a lot")
    #expect(TranscriptCleaner.clean("Cut it to 5 mm", language: "en") == "Cut it to 5 mm")
}

@Test func cleanerReturnsNothingForEmptyOrFillerOnlyDictation() {
    #expect(TranscriptCleaner.clean("", language: "en") == "")
    #expect(TranscriptCleaner.clean("   \n ", language: "en") == "")
    #expect(TranscriptCleaner.clean("um.", language: "en") == "")
    #expect(TranscriptCleaner.clean("Uh, um.", language: "en") == "")
    #expect(TranscriptCleaner.clean("(um)", language: "en") == "")
    #expect(TranscriptCleaner.clean("…hmm…", language: "en") == "")
    #expect(TranscriptCleaner.clean("Ok", language: "en") == "Ok")
    #expect(TranscriptCleaner.clean("?", language: "en") == "?")
}

@Test func cleanerDropsWordsCutOffAndRestarted() {
    #expect(TranscriptCleaner.clean("I- I think so", language: "en") == "I think so")
    #expect(TranscriptCleaner.clean("Th- the plan is set", language: "en") == "The plan is set")
    #expect(TranscriptCleaner.clean("we- we're ready", language: "en") == "we're ready")
    #expect(TranscriptCleaner.clean("Ask the co- co-founder", language: "en") == "Ask the co-founder")
    #expect(TranscriptCleaner.clean("Send it to- to Priya", language: "en") == "Send it to Priya")
    #expect(TranscriptCleaner.clean("and then I- it crashed", language: "en") == "and then it crashed")
    #expect(TranscriptCleaner.clean("It broke. Th- the build failed", language: "en") == "It broke. The build failed")
}

@Test func cleanerKeepsHyphenatedWordsThatAreNotFalseStarts() {
    #expect(TranscriptCleaner.clean("Pre- and post-flight checks", language: "en") == "Pre- and post-flight checks")
    #expect(TranscriptCleaner.clean("A well-known co-pilot", language: "en") == "A well-known co-pilot")
    #expect(TranscriptCleaner.clean("Use 5- 50 amp fuses", language: "en") == "Use 5- 50 amp fuses")
    #expect(TranscriptCleaner.clean("Play the A- and B-sides", language: "en") == "Play the A- and B-sides")
}

@Test func cleanerKeepsTailNumbersAndCodesIntact() {
    #expect(TranscriptCleaner.clean("Um, N123AB is on the ramp", language: "en") == "N123AB is on the ramp")
    #expect(TranscriptCleaner.clean("Check N123AB N123AB", language: "en") == "Check N123AB N123AB")
    #expect(TranscriptCleaner.clean("Flight 22 22 is late", language: "en") == "Flight 22 22 is late")
    #expect(TranscriptCleaner.clean("Gate five five", language: "en") == "Gate five five")
}

@Test func cleanerCombinesFillersStuttersAndRepairsInOneDictation() {
    #expect(TranscriptCleaner.clean("Um, so the the deck uh goes to Sam, no, to Priya. Due Friday.", language: "en")
            == "So the deck goes to Priya. Due Friday.")
    #expect(TranscriptCleaner.clean("Uhh I- I'll send the the invoice ummm tomorrow", language: "en")
            == "I'll send the invoice tomorrow")
}

@Test func cleanerOnlyTrimsOtherLanguages() {
    #expect(TranscriptCleaner.clean("  Ähm, das ist gut  ", language: "de") == "Ähm, das ist gut")
}

@Test func voiceCommandsKeepPeriodAsATimeSpan() {
    #expect(VoiceCommands.apply("we are still in the grace period") == "we are still in the grace period")
    #expect(VoiceCommands.apply("pay before the end of the billing period") == "pay before the end of the billing period")
    #expect(VoiceCommands.apply("we start the trial period") == "we start the trial period")
    #expect(VoiceCommands.apply("see you at noon period") == "see you at noon.")
    #expect(VoiceCommands.apply("we are closed until further notice period") == "we are closed until further notice.")
    #expect(VoiceCommands.apply("shipping is free period") == "shipping is free.")
    #expect(VoiceCommands.apply("extend the grace add a period") == "extend the grace.")
}

@Test func voiceCommandsKeepNewLineAfterAPossessive() {
    #expect(VoiceCommands.apply("we launched our new line of shoes") == "we launched our new line of shoes")
    #expect(VoiceCommands.apply("check their new line of credit") == "check their new line of credit")
    #expect(VoiceCommands.apply("first item new line second item") == "first item\nSecond item")
    #expect(VoiceCommands.apply("tell her comma we are late") == "tell her, we are late")
}
