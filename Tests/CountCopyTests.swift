import Foundation
import Testing

/// Checks that the count text comes from the string tables with real plural
/// forms. The defaults in code would print "1 days left".
struct CountCopyTests {
    private let calendar = TestCalendars.newYork()

    @Test func unitLabelsUsePluralForms() {
        #expect(CountCopy.unitText(result: days(1), category: .personal) == "day left")
        #expect(CountCopy.unitText(result: days(5), category: .personal) == "days left")
        #expect(CountCopy.unitText(result: days(-1), category: .personal) == "day ago")
        #expect(CountCopy.shortUnit(result: days(1)) == "day")
        #expect(CountCopy.shortUnit(result: days(2)) == "days")
    }

    @Test func loveCountUpSaysTogether() {
        let result = evaluate(target: date(2026, 1, 1), mode: .countUp, now: date(2026, 1, 2, 12))
        #expect(CountCopy.unitText(result: result, category: .love) == "day together")
        #expect(CountCopy.phrase(result: result, category: .love) == "1 day together")
        #expect(CountCopy.unitText(result: result, category: .family) == "day since")
    }

    @Test func phrasesKeepTheNumber() {
        #expect(CountCopy.phrase(result: days(1), category: .personal) == "1 day left")
        #expect(CountCopy.phrase(result: days(12), category: .personal) == "12 days left")
        #expect(CountCopy.shortPhrase(result: days(3)) == "3 days")
        #expect(CountCopy.daysLeft(1) == "1 day left")
        #expect(CountCopy.hoursLeft(5) == "5 hours left")
    }

    @Test func todayHasNoNumber() {
        let result = evaluate(target: date(2026, 6, 15), now: date(2026, 6, 15, 9))
        #expect(CountCopy.unitText(result: result, category: .personal) == "today")
        #expect(CountCopy.phrase(result: result, category: .personal) == "Today")
    }

    @Test func accessibilityReadsNameThenPhrase() {
        var snapshot = EventSnapshot.gallerySamples()[0]
        snapshot.title = "Trip"
        snapshot.category = .travel
        #expect(CountCopy.accessibility(snapshot: snapshot, result: days(2)) == "Trip, 2 days left")
    }

    @Test func breakdownIsLocalizedByFoundation() {
        let result = evaluate(target: date(2027, 3, 15), now: date(2026, 1, 10, 12))
        #expect(CountCopy.breakdown(result, locale: Locale(identifier: "en_US")) == "1 year, 2 months, 5 days")
        #expect(CountCopy.breakdown(result, locale: Locale(identifier: "de_DE")) == "1 Jahr, 2 Monate und 5 Tage")
        #expect(CountCopy.breakdown(days(0)) == "")
    }

    @Test func reminderTextUsesPlurals() {
        #expect(NotificationPlanner.message(category: .other, offset: 0, title: "Exam") == "Today. Coming up: Exam.")
        #expect(NotificationPlanner.message(category: .other, offset: 7, title: "Exam") == "In 7 days. Coming up: Exam.")
    }

    // MARK: - Helpers

    /// A date-only countdown `n` days away (negative for the past).
    private func days(_ n: Int) -> DateMathResult {
        let now = date(2026, 6, 15, 12)
        let target = calendar.date(byAdding: .day, value: n, to: date(2026, 6, 15))!
        return evaluate(target: target, now: now)
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
        TestCalendars.date(y, m, d, h, calendar: calendar)
    }

    private func evaluate(target: Date, mode: CountMode = .countdown, now: Date) -> DateMathResult {
        DateMath.evaluate(
            targetDate: target,
            includesTime: false,
            mode: mode,
            repeatRule: .none,
            now: now,
            calendar: calendar
        )
    }
}
