import Foundation
import Testing

/// New users see no full-screen ad until they have used the app for a while.
struct InterstitialGraceTests {
    private let calendar = TestCalendars.newYork()

    private func date(_ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    @Test func noInterstitialOnTheFirstDays() {
        #expect(!InterstitialGrace.allows(firstLaunch: date(1, 23), saves: 10, now: date(2, 1), calendar: calendar))
        #expect(InterstitialGrace.allows(firstLaunch: date(1, 23), saves: 10, now: date(3, 0), calendar: calendar))
    }

    @Test func noInterstitialBeforeTheThirdSave() {
        #expect(!InterstitialGrace.allows(firstLaunch: date(1), saves: 2, now: date(10), calendar: calendar))
        #expect(InterstitialGrace.allows(firstLaunch: date(1), saves: 3, now: date(10), calendar: calendar))
    }
}
