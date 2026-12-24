import Foundation
import Testing
@testable import BetterWisprCore

@Test func wave8TextTonesTreatADecimalBeforeTheFinalPeriodAsASentenceEnd() {
    #expect(StyleFormatter.apply(.casual, to: "We shipped version 1.2.") == "We shipped version 1.2")
    #expect(StyleFormatter.apply(.excited, to: "Growth was 4.5.") == "Growth was 4.5!")
    #expect(StyleFormatter.apply(.excited, to: "See you at 5 p.m.") == "See you at 5 p.m.")
    #expect(StyleFormatter.apply(.casual, to: "Visit example.com.") == "Visit example.com.")
    #expect(StyleFormatter.apply(.excited, to: "It costs 3.5") == "It costs 3.5")
}

@Test func wave8TextTriggerWordIsNotStrippedFromAContractionOrHyphenatedWord() {
    let slack = WritingMode(name: "Slack", triggerWords: ["slack"])
    #expect([slack].match(transcript: "Slack's down again.") == nil)
    #expect([slack].match(transcript: "Slack, ship it today.")?.transcript == "Ship it today.")
    let mail = WritingMode(name: "Mail", triggerWords: ["mail"])
    #expect([mail].match(transcript: "Check your e-mail.") == nil)
    #expect([mail].match(transcript: "Mail-merge the list") == nil)
    #expect([mail].match(transcript: "Reply to Sam, mail.")?.transcript == "Reply to Sam.")
}

@Test func wave8TextCorrectionKeepsALeadingDotInTheCorrectedName() {
    #expect(CorrectionLearner.corrections(from: "I build apps in dot net", to: "I build apps in .NET")
        == [LearnedCorrection(heard: "dot net", corrected: ".NET")])
    #expect(CorrectionLearner.corrections(from: "copy the dot env file", to: "copy the .env file")
        == [LearnedCorrection(heard: "dot env", corrected: ".env")])
    #expect(CorrectionLearner.corrections(from: "Wait...so kumr said", to: "Wait...so Kumar said")
        == [LearnedCorrection(heard: "kumr", corrected: "Kumar")])
}

@Test func wave8TextCorrectionDoesNotLearnAnAddedLeadingDotAlone() {
    // Learning "env" → ".env" would make a later "open .env" come out as "open ..env".
    #expect(CorrectionLearner.corrections(from: "copy the env file", to: "copy the .env file").isEmpty)
    #expect(CorrectionLearner.corrections(from: "built on asp net", to: "built on asp .NET").isEmpty)
    #expect(CorrectionLearner.corrections(from: "built on net", to: "built on .NET Core").isEmpty)
    #expect(CorrectionLearner.corrections(from: "source the env file", to: "source the .envrc file").isEmpty)
    #expect(CorrectionLearner.corrections(from: "add envy", to: "add .env").isEmpty)
    #expect(CorrectionLearner.corrections(from: "open the .net site", to: "open the .NET site")
        == [LearnedCorrection(heard: ".net", corrected: ".NET")])
    #expect(CorrectionLearner.corrections(from: "I write dotnet apps", to: "I write .NET apps")
        == [LearnedCorrection(heard: "dotnet", corrected: ".NET")])
}
