import Foundation
import Testing

@Suite struct FormatTests {
    @Test(arguments: [(20, "20 min"), (60, "1 h"), (90, "1 h 30 min"), (240, "4 h"), (0, "0 min"), (-90, "1 h 30 min")])
    func duration(minutes: Int, text: String) {
        #expect(Format.duration(minutes: minutes) == text)
    }

    @Test func durationFromSeconds() {
        #expect(Format.duration(seconds: 89) == "1 min")
        #expect(Format.duration(seconds: -300) == "5 min")
    }

    @Test func countdown() {
        #expect(Format.countdown(249) == "4:09")
        #expect(Format.countdown(248.2) == "4:09", "counting down rounds up")
        #expect(Format.countdown(3909) == "1:05:09")
        #expect(Format.countdown(-31.8) == "0:31", "overdue time rounds down, no sign")
        #expect(Format.countdown(0) == "0:00")
    }

    @Test func signedCountdown() {
        #expect(Format.signedCountdown(249) == "4:09")
        #expect(Format.signedCountdown(-31) == "+0:31")
    }

    @Test func signedMinutes() {
        #expect(Format.signedMinutes(300) == "+5 min")
        #expect(Format.signedMinutes(-300) == "−5 min")
    }
}
