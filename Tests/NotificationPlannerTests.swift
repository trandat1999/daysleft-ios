import Foundation
import Testing

struct NotificationPlannerTests {
    private let calendar = TestCalendars.newYork()

    @Test func dateOnlyReminderFiresAtNine() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 16, calendar: calendar)
        let plans = NotificationPlanner.plans(
            for: [testSnapshot(title: "See you", target: target)],
            now: now,
            calendar: calendar
        )
        #expect(plans.count == 1)
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: plans[0].fireDate)
        #expect(parts.year == 2026)
        #expect(parts.month == 6)
        #expect(parts.day == 16)
        #expect(parts.hour == 9)
        #expect(parts.minute == 0)
        #expect(plans[0].title == "See you")
        #expect(!plans[0].body.isEmpty)
    }

    @Test func missedMorningReminderIsSkipped() {
        let now = TestCalendars.date(2026, 6, 15, 10, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 15, calendar: calendar)
        let plans = NotificationPlanner.plans(
            for: [testSnapshot(target: target, offsets: [0, 1])],
            now: now,
            calendar: calendar
        )
        #expect(plans.isEmpty)
    }

    @Test func timedReminderKeepsTheEventTime() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let target = TestCalendars.date(2026, 6, 16, 18, 30, calendar: calendar)
        let plans = NotificationPlanner.plans(
            for: [testSnapshot(target: target, includesTime: true, offsets: [0, 1])],
            now: now,
            calendar: calendar
        )
        #expect(plans.count == 2)
        let earlier = calendar.dateComponents([.day, .hour, .minute], from: plans[0].fireDate)
        let later = calendar.dateComponents([.day, .hour, .minute], from: plans[1].fireDate)
        #expect(earlier.day == 15)
        #expect(earlier.hour == 18)
        #expect(earlier.minute == 30)
        #expect(later.day == 16)
        #expect(later.hour == 18)
        #expect(later.minute == 30)
    }

    @Test func plannerKeepsTheNearest64() {
        let now = TestCalendars.date(2026, 6, 15, 12, 0, calendar: calendar)
        let start = calendar.startOfDay(for: now)
        let events = (1...70).map { day in
            testSnapshot(
                title: "Day \(day)",
                target: calendar.date(byAdding: .day, value: day, to: start)!
            )
        }
        let plans = NotificationPlanner.plans(for: events, now: now, calendar: calendar, limit: 64)
        #expect(plans.count == 64)
        #expect(plans.first!.fireDate < plans.last!.fireDate)
        let firstDay = calendar.component(.day, from: plans[0].fireDate)
        #expect(firstDay == 16)
    }

    @Test func repeatingReminderUsesTheNextOccurrence() {
        let now = TestCalendars.date(2026, 3, 1, 12, 0, calendar: calendar)
        let original = TestCalendars.date(2024, 2, 29, calendar: calendar)
        let plans = NotificationPlanner.plans(
            for: [testSnapshot(target: original, repeatRule: .yearly)],
            now: now,
            calendar: calendar
        )
        #expect(plans.count == 1)
        let parts = calendar.dateComponents([.year, .month, .day, .hour], from: plans[0].fireDate)
        #expect(parts.year == 2027)
        #expect(parts.month == 2)
        #expect(parts.day == 28)
        #expect(parts.hour == 9)
    }
}
