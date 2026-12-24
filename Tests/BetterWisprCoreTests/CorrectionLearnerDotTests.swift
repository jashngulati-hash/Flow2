import Foundation
import Testing
@testable import BetterWisprCore

@Test func learnedCorrectionKeepsTheLeadingDotOfANameLikeDotNET() {
    #expect(CorrectionLearner.corrections(from: "I use dot net daily", to: "I use .NET daily")
            == [LearnedCorrection(heard: "dot net", corrected: ".NET")])
    #expect(CorrectionLearner.corrections(from: "copy the dot env file", to: "copy the .env file")
            == [LearnedCorrection(heard: "dot env", corrected: ".env")])
    // Ellipses and punctuation around ordinary words still don't count as part of the word.
    #expect(CorrectionLearner.corrections(from: "hello there", to: "...hello there").isEmpty)
    #expect(CorrectionLearner.corrections(from: "hello there", to: "hello there!").isEmpty)
    // Other users of the tokenizer still see plain words.
    #expect(CorrectionLearner.tokenize("use .NET daily") == ["use", "NET", "daily"])
}
