import Foundation
import Testing
@testable import BetterWisprCore

@Test func ordinalAfterAndStaysInWordsLikeWithoutAnd() {
    #expect(SpokenNumbers.apply("the one hundred and first time") == "the one hundred and first time")
    #expect(SpokenNumbers.apply("the one hundred first time") == "the one hundred first time")
    #expect(SpokenNumbers.apply("two thousand and tenth visitor") == "two thousand and tenth visitor")
    // A cardinal before "and" and a plain word still converts as before.
    #expect(SpokenNumbers.apply("one hundred and five apples") == "105 apples")
    #expect(SpokenNumbers.apply("two hundred and then some") == "200 and then some")
}
