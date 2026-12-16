import Foundation

/// A date in the East Asian lunisolar calendar.
struct LunarDate: Equatable, Sendable {
    var day: Int
    var month: Int
    var year: Int
    var isLeapMonth: Bool
}

/// A plain Gregorian day, free of any time zone.
struct SolarDay: Equatable, Sendable {
    var year: Int
    var month: Int
    var day: Int
}

/// Lunisolar calendar from astronomical new moons and solar terms, after Ho Ngoc Duc's
/// algorithm. The time zone decides which day a new moon falls on, which is why the
/// Vietnamese (UTC+7), Chinese (UTC+8) and Korean (UTC+9) calendars differ in a few years.
/// The Android app ports this file line for line; keep both and their tests in step.
enum LunarCalendar {
    /// Hours east of UTC used for the calendar of a region.
    static func timeZoneHours(region: String?) -> Double {
        switch region?.uppercased() {
        case "VN": 7
        case "KR", "KP": 9
        default: 8
        }
    }

    static var deviceTimeZoneHours: Double {
        timeZoneHours(region: Locale.current.region?.identifier)
    }

    /// Short label such as "Lunar 15/8" for the day `date` falls on in `calendar`.
    static func label(for date: Date, calendar: Calendar = .current, timeZoneHours tz: Double = deviceTimeZoneHours) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let lunar = lunarDate(
            for: SolarDay(year: parts.year ?? 2000, month: parts.month ?? 1, day: parts.day ?? 1),
            timeZoneHours: tz
        )
        return lunar.isLeapMonth
            ? String(localized: "Lunar \(lunar.day)/\(lunar.month), leap month")
            : String(localized: "Lunar \(lunar.day)/\(lunar.month)")
    }

    static func lunarDate(for solar: SolarDay, timeZoneHours tz: Double) -> LunarDate {
        let dayNumber = julianDay(solar)
        let monthStart = newMoonDay(monthIndex(containing: dayNumber, tz), tz)
        var a11 = lunarMonth11(solar.year, tz)
        var b11 = a11
        var lunarYear: Int
        if a11 >= monthStart {
            lunarYear = solar.year
            a11 = lunarMonth11(solar.year - 1, tz)
        } else {
            lunarYear = solar.year + 1
            b11 = lunarMonth11(solar.year + 1, tz)
        }
        let lunarDay = dayNumber - monthStart + 1
        let diff = Int(floor(Double(monthStart - a11) / 29))
        var isLeap = false
        var lunarMonth = diff + 11
        if b11 - a11 > 365 {
            let leapMonthDiff = leapMonthOffset(a11, tz)
            if diff >= leapMonthDiff {
                lunarMonth = diff + 10
                if diff == leapMonthDiff {
                    isLeap = true
                }
            }
        }
        if lunarMonth > 12 {
            lunarMonth -= 12
        }
        if lunarMonth >= 11 && diff < 4 {
            lunarYear -= 1
        }
        return LunarDate(day: lunarDay, month: lunarMonth, year: lunarYear, isLeapMonth: isLeap)
    }

    /// The Gregorian day of a lunar date. A day past the end of a 29-day month falls on the
    /// month's last day, and a leap month the year does not have falls on the regular month.
    static func solarDay(for lunar: LunarDate, timeZoneHours tz: Double) -> SolarDay {
        let start = monthStart(month: lunar.month, year: lunar.year, leap: lunar.isLeapMonth, tz)
            ?? monthStart(month: lunar.month, year: lunar.year, leap: false, tz)!
        let length = newMoonDay(start.k + 1, tz) - start.day
        let day = min(max(lunar.day, 1), length)
        return solarDay(julianDay: start.day + day - 1)
    }

    /// Start of every lunar month in turn, from the month that contains `solar`.
    static func monthStarts(from solar: SolarDay, count: Int, timeZoneHours tz: Double) -> [(start: Int, length: Int)] {
        let k = monthIndex(containing: julianDay(solar), tz)
        return (0..<count).map { offset in
            let start = newMoonDay(k + offset, tz)
            return (start, newMoonDay(k + offset + 1, tz) - start)
        }
    }

    // MARK: - Julian day numbers

    static func julianDay(_ solar: SolarDay) -> Int {
        let a = (14 - solar.month) / 12
        let y = solar.year + 4800 - a
        let m = solar.month + 12 * a - 3
        return solar.day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    static func solarDay(julianDay jd: Int) -> SolarDay {
        let a = jd + 32044
        let b = (4 * a + 3) / 146097
        let c = a - (b * 146097) / 4
        let d = (4 * c + 3) / 1461
        let e = c - (1461 * d) / 4
        let m = (5 * e + 2) / 153
        let day = e - (153 * m + 2) / 5 + 1
        let month = m + 3 - 12 * (m / 10)
        let year = b * 100 + d - 4800 + m / 10
        return SolarDay(year: year, month: month, day: day)
    }

    // MARK: - Astronomy

    private static func monthStart(month: Int, year: Int, leap: Bool, _ tz: Double) -> (day: Int, k: Int)? {
        let a11: Int
        let b11: Int
        if month < 11 {
            a11 = lunarMonth11(year - 1, tz)
            b11 = lunarMonth11(year, tz)
        } else {
            a11 = lunarMonth11(year, tz)
            b11 = lunarMonth11(year + 1, tz)
        }
        var offset = month - 11
        if offset < 0 {
            offset += 12
        }
        if b11 - a11 > 365 {
            let leapOffset = leapMonthOffset(a11, tz)
            var leapMonth = leapOffset - 2
            if leapMonth < 0 {
                leapMonth += 12
            }
            if leap && month != leapMonth {
                return nil
            } else if leap || offset >= leapOffset {
                offset += 1
            }
        } else if leap {
            return nil
        }
        let k = Int(floor(0.5 + (Double(a11) - 2415021.076998695) / 29.530588853))
        return (newMoonDay(k + offset, tz), k + offset)
    }

    /// Index of the new moon that starts the month containing `dayNumber`. The first guess
    /// can be a month off near a new moon, so step until it brackets the day.
    private static func monthIndex(containing dayNumber: Int, _ tz: Double) -> Int {
        var k = Int(floor((Double(dayNumber) - 2415021.076998695) / 29.530588853))
        while newMoonDay(k, tz) > dayNumber {
            k -= 1
        }
        while newMoonDay(k + 1, tz) <= dayNumber {
            k += 1
        }
        return k
    }

    private static func newMoonDay(_ k: Int, _ tz: Double) -> Int {
        Int(floor(newMoon(k) + 0.5 + tz / 24))
    }

    private static func sunLongitudeSector(_ dayNumber: Int, _ tz: Double) -> Int {
        Int(floor(sunLongitude(Double(dayNumber) - 0.5 - tz / 24) / Double.pi * 6))
    }

    private static func lunarMonth11(_ year: Int, _ tz: Double) -> Int {
        let off = julianDay(SolarDay(year: year, month: 12, day: 31)) - 2415021
        let k = Int(floor(Double(off) / 29.530588853))
        var nm = newMoonDay(k, tz)
        if sunLongitudeSector(nm, tz) >= 9 {
            nm = newMoonDay(k - 1, tz)
        }
        return nm
    }

    private static func leapMonthOffset(_ a11: Int, _ tz: Double) -> Int {
        let k = Int(floor((Double(a11) - 2415021.076998695) / 29.530588853 + 0.5))
        var last = 0
        var i = 1
        var arc = sunLongitudeSector(newMoonDay(k + i, tz), tz)
        repeat {
            last = arc
            i += 1
            arc = sunLongitudeSector(newMoonDay(k + i, tz), tz)
        } while arc != last && i < 14
        return i - 1
    }

    /// Julian day of the k-th new moon after 1900-01-01.
    private static func newMoon(_ k: Int) -> Double {
        let kd = Double(k)
        let t = kd / 1236.85
        let t2 = t * t
        let t3 = t2 * t
        let dr = Double.pi / 180
        var jd1 = 2415020.75933 + 29.53058868 * kd + 0.0001178 * t2 - 0.000000155 * t3
        jd1 += 0.00033 * sin((166.56 + 132.87 * t - 0.009173 * t2) * dr)
        let m = 359.2242 + 29.10535608 * kd - 0.0000333 * t2 - 0.00000347 * t3
        let mpr = 306.0253 + 385.81691806 * kd + 0.0107306 * t2 + 0.00001236 * t3
        let f = 21.2964 + 390.67050646 * kd - 0.0016528 * t2 - 0.00000239 * t3
        var c1 = (0.1734 - 0.000393 * t) * sin(m * dr) + 0.0021 * sin(2 * dr * m)
        c1 = c1 - 0.4068 * sin(mpr * dr) + 0.0161 * sin(dr * 2 * mpr)
        c1 = c1 - 0.0004 * sin(dr * 3 * mpr)
        c1 = c1 + 0.0104 * sin(dr * 2 * f) - 0.0051 * sin(dr * (m + mpr))
        c1 = c1 - 0.0074 * sin(dr * (m - mpr)) + 0.0004 * sin(dr * (2 * f + m))
        c1 = c1 - 0.0004 * sin(dr * (2 * f - m)) - 0.0006 * sin(dr * (2 * f + mpr))
        c1 = c1 + 0.0010 * sin(dr * (2 * f - mpr)) + 0.0005 * sin(dr * (2 * mpr + m))
        let deltaT: Double
        if t < -11 {
            deltaT = 0.001 + 0.000839 * t + 0.0002261 * t2 - 0.00000845 * t3 - 0.000000081 * t * t3
        } else {
            deltaT = -0.000278 + 0.000265 * t + 0.000262 * t2
        }
        return jd1 + c1 - deltaT
    }

    /// Sun's ecliptic longitude in radians, 0 to 2π.
    private static func sunLongitude(_ jdn: Double) -> Double {
        let t = (jdn - 2451545.0) / 36525
        let t2 = t * t
        let dr = Double.pi / 180
        let m = 357.52910 + 35999.05030 * t - 0.0001559 * t2 - 0.00000048 * t * t2
        let l0 = 280.46645 + 36000.76983 * t + 0.0003032 * t2
        var dl = (1.914600 - 0.004817 * t - 0.000014 * t2) * sin(dr * m)
        dl += (0.019993 - 0.000101 * t) * sin(dr * 2 * m) + 0.000290 * sin(dr * 3 * m)
        var l = (l0 + dl) * dr
        l -= Double.pi * 2 * floor(l / (Double.pi * 2))
        return l
    }
}
