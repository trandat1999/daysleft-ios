import Foundation
import Testing

struct DateMathTests {
    private let calendar = TestCalendars.newYork()

    @Test func dateOnlySameDayIsToday() {
        let now = TestCalendars.date(2026, 6, 15, 15, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .today)
        #expect(result.totalDays == 0)
        #expect(result.showsLiveTimer == false)
    }

    @Test func dateOnlyTomorrowIsOneDayLeft() {
        let now = TestCalendars.date(2026, 6, 1, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 11, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .left)
        #expect(result.totalDays == 10)
    }

    @Test func dateOnlyYesterdayIsOneDayAgo() {
        let now = TestCalendars.date(2026, 6, 11, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 1, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .ago)
        #expect(result.totalDays == 10)
    }

    @Test func midnightBoundaryIsStillOneCalendarDay() {
        let now = TestCalendars.date(2026, 6, 14, 23, 30, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .left)
        #expect(result.totalDays == 1)
        #expect(result.hours == 0)
    }

    @Test func justAfterMidnightOnTheEventDayIsToday() {
        let now = TestCalendars.date(2026, 6, 15, 0, 10, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .today)
        #expect(result.totalDays == 0)
    }

    @Test func springForwardDoesNotSkipACalendarDay() {
        let march7 = TestCalendars.date(2026, 3, 7, 12, 0, calendar: calendar)
        let march8 = TestCalendars.date(2026, 3, 8, calendar: calendar)
        let march8Noon = TestCalendars.date(2026, 3, 8, 12, 0, calendar: calendar)
        let march9 = TestCalendars.date(2026, 3, 9, calendar: calendar)
        #expect(evaluate(target: march8, now: march7).totalDays == 1)
        #expect(evaluate(target: march9, now: march8Noon).totalDays == 1)
        #expect(evaluate(target: march9, now: march7).totalDays == 2)
    }

    @Test func fallBackDoesNotDoubleACalendarDay() {
        let october31 = TestCalendars.date(2026, 10, 31, 12, 0, calendar: calendar)
        let november1 = TestCalendars.date(2026, 11, 1, 12, 0, calendar: calendar)
        let november2 = TestCalendars.date(2026, 11, 2, calendar: calendar)
        #expect(evaluate(target: november2, now: november1).totalDays == 1)
        #expect(evaluate(target: november2, now: october31).totalDays == 2)
    }

    @Test func timedHoursStayConsistentAcrossSpringForward() {
        let now = TestCalendars.date(2026, 3, 8, 1, 30, calendar: calendar)
        let target = TestCalendars.date(2026, 3, 8, 4, 0, calendar: calendar)
        let result = evaluate(target: target, includesTime: true, now: now)
        let parts = calendar.dateComponents([.hour, .minute], from: now, to: target)
        #expect(abs(target.timeIntervalSince(now) - 5_400) < 1)
        #expect(result.totalDays == 0)
        #expect(result.hours == parts.hour)
        #expect(result.minutes == parts.minute)
        #expect(result.showsLiveTimer == true)
        #expect(result.direction == .left)
    }

    @Test func leapDayNextYearClampsToFebruary28() {
        let original = TestCalendars.date(2024, 2, 29, calendar: calendar)
        let now = TestCalendars.date(2024, 3, 1, 9, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .yearly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2025)
        #expect(parts.month == 2)
        #expect(parts.day == 28)
        #expect(result.direction == .left)
    }

    @Test func leapDayReturnsItselfOnThatDay() {
        let original = TestCalendars.date(2024, 2, 29, calendar: calendar)
        let now = TestCalendars.date(2024, 2, 29, 10, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .yearly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2024)
        #expect(parts.month == 2)
        #expect(parts.day == 29)
        #expect(result.direction == .today)
    }

    @Test func leapDayReturnsFebruary29InTheNextLeapYear() {
        let original = TestCalendars.date(2024, 2, 29, calendar: calendar)
        let now = TestCalendars.date(2028, 1, 1, 8, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .yearly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2028)
        #expect(parts.month == 2)
        #expect(parts.day == 29)
    }

    @Test func futureOriginalYearlyDoesNotJumpBackward() {
        let original = TestCalendars.date(2027, 12, 31, calendar: calendar)
        let now = TestCalendars.date(2026, 6, 1, 12, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .yearly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2027)
        #expect(parts.month == 12)
        #expect(parts.day == 31)
        #expect(result.direction == .left)
    }

    @Test func yearlyLaterThisYear() {
        let original = TestCalendars.date(2020, 12, 31, calendar: calendar)
        let now = TestCalendars.date(2026, 6, 1, 12, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .yearly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2026)
        #expect(parts.month == 12)
        #expect(parts.day == 31)
    }

    @Test func yearlyAlreadyPassedMovesToNextYear() {
        let original = TestCalendars.date(2020, 12, 31, calendar: calendar)
        let now = TestCalendars.date(2027, 1, 2, 12, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .yearly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2027)
        #expect(parts.month == 12)
        #expect(parts.day == 31)
    }

    @Test func monthlyClampsJanuary31ToFebruary28() {
        let original = TestCalendars.date(2026, 1, 31, calendar: calendar)
        let now = TestCalendars.date(2026, 2, 1, 9, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .monthly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2026)
        #expect(parts.month == 2)
        #expect(parts.day == 28)
    }

    @Test func monthlyAfterClampMovesToMarch31() {
        let original = TestCalendars.date(2026, 1, 31, calendar: calendar)
        let now = TestCalendars.date(2026, 3, 1, 9, 0, calendar: calendar)
        let result = evaluate(target: original, repeatRule: .monthly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(parts.year == 2026)
        #expect(parts.month == 3)
        #expect(parts.day == 31)
    }

    @Test func repeatNoneStaysOnTheOriginalDateWhenPast() {
        let original = TestCalendars.date(2020, 1, 1, calendar: calendar)
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let result = evaluate(target: original, now: now)
        let expected = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: original),
            to: calendar.startOfDay(for: now)
        ).day
        #expect(result.direction == .ago)
        #expect(result.referenceDate == calendar.startOfDay(for: original))
        #expect(result.totalDays == expected)
        #expect(result.totalDays > 2000)
    }

    @Test func countdownFuture() {
        let now = TestCalendars.date(2026, 6, 1, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 11, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .left)
        #expect(result.totalDays == 10)
        #expect(result.referenceDate == target)
    }

    @Test func countdownPast() {
        let now = TestCalendars.date(2026, 6, 11, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 1, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .ago)
        #expect(result.totalDays == 10)
    }

    @Test func countUpPast() {
        let now = TestCalendars.date(2026, 6, 11, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 1, calendar: calendar)
        let result = evaluate(target: target, mode: .countUp, now: now)
        #expect(result.direction == .since)
        #expect(result.totalDays == 10)
    }

    @Test func countUpFutureBehavesAsLeft() {
        let now = TestCalendars.date(2026, 6, 1, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 11, calendar: calendar)
        let result = evaluate(target: target, mode: .countUp, now: now)
        #expect(result.direction == .left)
        #expect(result.totalDays == 10)
    }

    @Test func autoFutureCountsDown() {
        let now = TestCalendars.date(2026, 6, 1, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 11, calendar: calendar)
        let result = evaluate(target: target, mode: .auto, now: now)
        #expect(result.direction == .left)
        #expect(result.totalDays == 10)
    }

    @Test func autoPastCountsUpFromTheOriginalDate() {
        let now = TestCalendars.date(2026, 6, 11, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 1, calendar: calendar)
        let result = evaluate(target: target, mode: .auto, now: now)
        #expect(result.direction == .since)
        #expect(result.totalDays == 10)
        #expect(result.referenceDate == target)
    }

    @Test func autoRepeatingCountsDownToTheNextOccurrence() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let original = calendar.date(byAdding: .day, value: -10, to: calendar.startOfDay(for: now))!
        let result = evaluate(target: original, mode: .auto, repeatRule: .yearly, now: now)
        let parts = calendar.dateComponents([.year, .month, .day], from: result.referenceDate)
        #expect(result.direction == .left)
        #expect(parts.year == 2027)
        #expect(parts.month == 6)
        #expect(parts.day == 5)
    }

    @Test func countUpIgnoresRepeatForTheTotal() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let original = calendar.date(byAdding: .day, value: -400, to: calendar.startOfDay(for: now))!
        let result = evaluate(target: original, mode: .countUp, repeatRule: .yearly, now: now)
        #expect(result.direction == .since)
        #expect(result.totalDays == 400)
    }

    @Test func includesTimeUnder24HoursRequestsATimer() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, 15, 0, calendar: calendar)
        let result = evaluate(target: target, includesTime: true, now: now)
        #expect(result.direction == .left)
        #expect(result.totalDays == 0)
        #expect(result.hours == 3)
        #expect(result.minutes == 0)
        #expect(result.showsLiveTimer == true)
    }

    @Test func includesTimeOver24HoursDoesNotRequestATimer() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 16, 18, 0, calendar: calendar)
        let result = evaluate(target: target, includesTime: true, now: now)
        #expect(result.showsLiveTimer == false)
        #expect(result.totalDays == 1)
        #expect(result.direction == .left)
    }

    @Test func breakdownYearsMonthsAndDays() {
        let now = TestCalendars.date(2026, 1, 10, calendar: calendar)
        let target = TestCalendars.date(2027, 3, 15, calendar: calendar)
        let result = evaluate(target: target, now: now)
        let total = calendar.dateComponents([.day], from: now, to: target).day
        #expect(result.years == 1)
        #expect(result.months == 2)
        #expect(result.componentDays == 5)
        #expect(result.totalDays == total)
        #expect(result.weeks == (total ?? 0) / 7)
    }

    @Test func weeksComeFromTheTotalDayCount() {
        let now = TestCalendars.date(2026, 1, 1, calendar: calendar)
        let target = TestCalendars.date(2026, 1, 21, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.totalDays == 20)
        #expect(result.weeks == 2)
        #expect(result.years == 0)
        #expect(result.months == 0)
        #expect(result.componentDays == 20)
    }

    @Test func farFutureDoesNotCrash() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2100, 1, 1, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .left)
        #expect(result.totalDays > 1000)
    }

    @Test func farPastDoesNotCrash() {
        let now = TestCalendars.date(2026, 1, 1, 12, 0, calendar: calendar)
        let target = TestCalendars.date(1970, 1, 1, calendar: calendar)
        let result = evaluate(target: target, now: now)
        #expect(result.direction == .ago)
        #expect(result.totalDays > 9000)
    }

    @Test func timeZoneChangesTheCalendarDay() {
        let newYork = TestCalendars.newYork()
        let utc = TestCalendars.utc()
        let target = TestCalendars.date(2026, 6, 15, calendar: newYork)
        let now = TestCalendars.date(2026, 6, 15, 2, 0, calendar: utc)
        let utcResult = DateMath.evaluate(
            targetDate: target,
            includesTime: false,
            mode: .countdown,
            repeatRule: .none,
            now: now,
            calendar: utc
        )
        let nyResult = DateMath.evaluate(
            targetDate: target,
            includesTime: false,
            mode: .countdown,
            repeatRule: .none,
            now: now,
            calendar: newYork
        )
        #expect(utcResult.direction == .today)
        #expect(nyResult.direction == .left)
        #expect(nyResult.totalDays == 1)
    }

    @Test func todayTimedStillUpcomingIsLeft() {
        let now = TestCalendars.date(2026, 6, 15, 8, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, 18, 0, calendar: calendar)
        let result = evaluate(target: target, includesTime: true, now: now)
        #expect(result.direction == .left)
        #expect(result.hours == 10)
        #expect(result.minutes == 0)
        #expect(result.totalDays == 0)
        #expect(result.showsLiveTimer == true)
    }

    @Test func todayTimedAlreadyPassedIsAgo() {
        let now = TestCalendars.date(2026, 6, 15, 20, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, 18, 0, calendar: calendar)
        let result = evaluate(target: target, includesTime: true, now: now)
        #expect(result.direction == .ago)
        #expect(result.hours == 2)
        #expect(result.totalDays == 0)
        #expect(result.showsLiveTimer == false)
    }

    @Test func dateOnlyIgnoresClockTime() {
        let now = TestCalendars.date(2026, 6, 15, 9, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, 18, 0, calendar: calendar)
        let result = evaluate(target: target, includesTime: false, now: now)
        #expect(result.direction == .today)
        #expect(result.totalDays == 0)
        #expect(result.hours == 0)
    }

    @Test func leapDayKeepsTheClockTimeWhenClamped() {
        let original = TestCalendars.date(2024, 2, 29, 10, 30, calendar: calendar)
        let now = TestCalendars.date(2024, 3, 1, calendar: calendar)
        let next = NextOccurrence.date(
            original: original,
            rule: .yearly,
            includesTime: true,
            now: now,
            calendar: calendar
        )
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: next)
        #expect(parts.year == 2025)
        #expect(parts.month == 2)
        #expect(parts.day == 28)
        #expect(parts.hour == 10)
        #expect(parts.minute == 30)
    }

    @Test func monthlyPreservesClockTime() {
        let original = TestCalendars.date(2026, 1, 31, 18, 30, calendar: calendar)
        let now = TestCalendars.date(2026, 2, 1, 8, 0, calendar: calendar)
        let next = NextOccurrence.date(
            original: original,
            rule: .monthly,
            includesTime: true,
            now: now,
            calendar: calendar
        )
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: next)
        #expect(parts.year == 2026)
        #expect(parts.month == 2)
        #expect(parts.day == 28)
        #expect(parts.hour == 18)
        #expect(parts.minute == 30)
    }

    @Test func freeTierLimits() {
        #expect(FreeTier.canCreateEvent(existingCount: 1, isPro: false))
        #expect(FreeTier.canCreateEvent(existingCount: 2, isPro: false) == false)
        #expect(FreeTier.canCreateEvent(existingCount: 50, isPro: true))
        #expect(FreeTier.canUseTheme(isPremium: true, isPro: false) == false)
        #expect(FreeTier.canUseTheme(isPremium: true, isPro: true))
        #expect(FreeTier.canUseLargeWidget(isPro: false) == false)
        #expect(FreeTier.canUseLargeWidget(isPro: true))
    }

    @Test func pinnedEventsSortFirst() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let soon = testSnapshot(
            title: "Soon",
            target: TestCalendars.date(2026, 6, 16, calendar: calendar)
        )
        let pinned = testSnapshot(
            title: "Pinned",
            target: TestCalendars.date(2026, 6, 25, calendar: calendar),
            pinned: true
        )
        let sorted = EventSorting.nearestFirst([soon, pinned], now: now, calendar: calendar)
        #expect(sorted.map(\.title) == ["Pinned", "Soon"])
    }

    private func evaluate(
        target: Date,
        includesTime: Bool = false,
        mode: CountMode = .countdown,
        repeatRule: RepeatRule = .none,
        now: Date
    ) -> DateMathResult {
        DateMath.evaluate(
            targetDate: target,
            includesTime: includesTime,
            mode: mode,
            repeatRule: repeatRule,
            now: now,
            calendar: calendar
        )
    }
}
