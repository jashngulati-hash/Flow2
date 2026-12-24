import Foundation
import Testing
@testable import BetterWisprCore

@Test func speechAPIChunksNeverEndWithASliverOrExceedTheLimit() {
    // 125.05 s used to upload a 0.05 s clip on its own, which servers reject.
    let ranges = SpeechAudio.ranges(duration: 125.05, seconds: 125)
    #expect(ranges.count == 2)
    #expect(ranges.first?.lowerBound == 0 && ranges.last?.upperBound == 125.05)
    #expect(ranges.allSatisfy { $0.upperBound - $0.lowerBound >= 1 && $0.upperBound - $0.lowerBound <= 125 })
    #expect(zip(ranges, ranges.dropFirst()).allSatisfy { $0.upperBound == $1.lowerBound })

    let sarvam = SpeechAudio.ranges(duration: 75.2, seconds: 25)
    #expect(sarvam.count == 4)
    #expect(sarvam.prefix(2) == [0..<25, 25..<50])
    #expect(sarvam.allSatisfy { $0.upperBound - $0.lowerBound >= 1 && $0.upperBound - $0.lowerBound <= 25 })
    #expect(sarvam.last?.upperBound == 75.2)

    // Exact multiples, a normal tail and a short recording are unchanged.
    #expect(SpeechAudio.ranges(duration: 250, seconds: 125) == [0..<125, 125..<250])
    #expect(SpeechAudio.ranges(duration: 130, seconds: 125) == [0..<125, 125..<130])
    #expect(SpeechAudio.ranges(duration: 0.4, seconds: 125) == [0..<0.4])
}
