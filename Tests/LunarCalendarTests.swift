import Foundation
import Testing

/// The Android app runs the same cases in LunarCalendarTest.kt.
struct LunarCalendarTests {
    private let calendar = TestCalendars.newYork()
    private let vietnam = 7.0
    private let china = 8.0

    private func lunar(_ day: Int, _ month: Int, _ year: Int, leap: Bool = false) -> LunarDate {
        LunarDate(day: day, month: month, year: year, isLeapMonth: leap)
    }

    private func solar(_ year: Int, _ month: Int, _ day: Int) -> SolarDay {
        SolarDay(year: year, month: month, day: day)
    }

    @Test func lunarNewYearDates() {
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 2023), timeZoneHours: vietnam) == solar(2023, 1, 22))
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 2024), timeZoneHours: vietnam) == solar(2024, 2, 10))
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 2025), timeZoneHours: vietnam) == solar(2025, 1, 29))
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 2026), timeZoneHours: vietnam) == solar(2026, 2, 17))
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 2027), timeZoneHours: vietnam) == solar(2027, 2, 6))
    }

    @Test func vietnameseAndChineseCalendarsDifferIn2007And1985() {
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 2007), timeZoneHours: vietnam) == solar(2007, 2, 17))
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 2007), timeZoneHours: china) == solar(2007, 2, 18))
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 1985), timeZoneHours: vietnam) == solar(1985, 1, 21))
        #expect(LunarCalendar.solarDay(for: lunar(1, 1, 1985), timeZoneHours: china) == solar(1985, 2, 20))
    }

    @Test func midAutumn() {
        #expect(LunarCalendar.solarDay(for: lunar(15, 8, 2025), timeZoneHours: vietnam) == solar(2025, 10, 6))
        #expect(LunarCalendar.solarDay(for: lunar(15, 8, 2026), timeZoneHours: vietnam) == solar(2026, 9, 25))
    }

    @Test func leapMonths() {
        #expect(LunarCalendar.lunarDate(for: solar(2025, 7, 25), timeZoneHours: vietnam) == lunar(1, 6, 2025, leap: true))
        #expect(LunarCalendar.lunarDate(for: solar(2023, 3, 22), timeZoneHours: china) == lunar(1, 2, 2023, leap: true))
        #expect(LunarCalendar.lunarDate(for: solar(2024, 2, 10), timeZoneHours: vietnam) == lunar(1, 1, 2024))
    }

    @Test func everyDayRoundTrips() {
        for tz in [vietnam, china, 9.0] {
            var jd = LunarCalendar.julianDay(solar(1950, 1, 1))
            let end = LunarCalendar.julianDay(solar(2100, 12, 31))
            while jd <= end {
                let day = LunarCalendar.solarDay(julianDay: jd)
                let back = LunarCalendar.solarDay(for: LunarCalendar.lunarDate(for: day, timeZoneHours: tz), timeZoneHours: tz)
                #expect(back == day, "tz \(tz): \(day)")
                if back != day { return }
                jd += 1
            }
        }
    }

    @Test func missingThirtiethFallsOnTheTwentyNinth() throws {
        let months = LunarCalendar.monthStarts(from: solar(2026, 1, 1), count: 24, timeZoneHours: vietnam)
        let short = try #require(months.first { $0.length == 29 })
        let first = LunarCalendar.lunarDate(for: LunarCalendar.solarDay(julianDay: short.start), timeZoneHours: vietnam)
        var thirtieth = first
        thirtieth.day = 30
        let expected = LunarCalendar.solarDay(julianDay: short.start + 28)
        #expect(LunarCalendar.solarDay(for: thirtieth, timeZoneHours: vietnam) == expected)
    }

    @Test func missingLeapMonthFallsOnTheRegularMonth() {
        let day = LunarCalendar.solarDay(for: lunar(1, 6, 2026, leap: true), timeZoneHours: vietnam)
        #expect(day == LunarCalendar.solarDay(for: lunar(1, 6, 2026), timeZoneHours: vietnam))
    }

    @Test func lunarYearlyFindsTheNextNewYear() {
        let original = TestCalendars.date(2024, 2, 10, calendar: calendar)
        let now = TestCalendars.date(2026, 12, 16, 10, 0, calendar: calendar)
        let next = NextOccurrence.nextLunarYearly(original: original, includesTime: false, now: now, calendar: calendar, timeZoneHours: vietnam)
        #expect(next == TestCalendars.date(2027, 2, 6, calendar: calendar))
    }

    @Test func lunarYearlyIsTodayOnTheDay() {
        let original = TestCalendars.date(2024, 2, 10, calendar: calendar)
        let now = TestCalendars.date(2026, 2, 17, 20, 0, calendar: calendar)
        let next = NextOccurrence.nextLunarYearly(original: original, includesTime: false, now: now, calendar: calendar, timeZoneHours: vietnam)
        #expect(next == TestCalendars.date(2026, 2, 17, calendar: calendar))
    }

    @Test func lunarYearlyKeepsTheTime() {
        let original = TestCalendars.date(2025, 10, 6, 19, 30, calendar: calendar)
        let now = TestCalendars.date(2026, 1, 1, calendar: calendar)
        let next = NextOccurrence.nextLunarYearly(original: original, includesTime: true, now: now, calendar: calendar, timeZoneHours: vietnam)
        #expect(next == TestCalendars.date(2026, 9, 25, 19, 30, calendar: calendar))
    }

    @Test func lunarMonthlyRepeatsTheSameLunarDay() {
        // 15th of the 8th lunar month, 2025.
        let original = TestCalendars.date(2025, 10, 6, calendar: calendar)
        let now = TestCalendars.date(2025, 10, 7, calendar: calendar)
        let next = NextOccurrence.nextLunarMonthly(original: original, includesTime: false, now: now, calendar: calendar, timeZoneHours: vietnam)
        let parts = calendar.dateComponents([.year, .month, .day], from: next)
        let nextLunar = LunarCalendar.lunarDate(for: solar(parts.year!, parts.month!, parts.day!), timeZoneHours: vietnam)
        #expect(nextLunar == lunar(15, 9, 2025))
        #expect(next > now)
    }

    @Test func regionPicksTheCalendar() {
        #expect(LunarCalendar.timeZoneHours(region: "VN") == 7)
        #expect(LunarCalendar.timeZoneHours(region: "KR") == 9)
        #expect(LunarCalendar.timeZoneHours(region: "US") == 8)
        #expect(LunarCalendar.timeZoneHours(region: nil) == 8)
    }
}
