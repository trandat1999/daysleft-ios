import SwiftUI
import UIKit
import WidgetKit

struct CountdownView: View {
    var snapshot: EventSnapshot
    var theme: Theme
    var layout: CountdownLayout
    var now: Date = .now
    var calendar: Calendar = .current
    var isAccented: Bool = false
    var showsBranding: Bool = false

    @ScaledMetric(relativeTo: .largeTitle) private var typeScale: CGFloat = 1

    private var result: DateMathResult {
        DateMath.evaluate(snapshot: snapshot, now: now, calendar: calendar)
    }

    private var usesLightText: Bool {
        if isAccented { return false }
        if snapshot.backgroundImageData != nil && theme.layout != .polaroid { return true }
        return theme.prefersLightText
    }

    private var textColor: Color {
        if isAccented { return .primary }
        if usesLightText { return .white }
        return theme.foreground
    }

    private var secondaryColor: Color {
        if isAccented { return .secondary }
        if usesLightText { return .white.opacity(0.82) }
        return theme.muted
    }

    private var alignment: HorizontalAlignment {
        switch theme.chrome.alignment {
        case .center: .center
        case .trailing: .trailing
        case .leading: .leading
        }
    }

    var body: some View {
        Group {
            switch layout {
            case .inline:
                inline
            case .circular:
                circular
            case .rectangular:
                rectangular
            case .row:
                row
            default:
                featured
            }
        }
        .foregroundStyle(textColor)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CountCopy.accessibility(snapshot: snapshot, result: result))
    }

    private var featured: some View {
        Group {
            switch theme.layout {
            case .polaroid:
                polaroid
            case .calendar:
                calendarCard
            case .poster:
                poster
            case .progress:
                progressCard
            case .neon:
                neon
            case .sunset:
                stack(alignment: .center)
            case .minimal, .unknown:
                stack(alignment: alignment)
            }
        }
    }

    private var heroSize: CGFloat {
        let base: CGFloat
        switch layout {
        case .story: base = 132
        case .square: base = 96
        case .medium: base = 64
        case .small: base = 52
        default: base = 56
        }
        return base * theme.style(.value).sizeScale
    }

    private func stack(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            titleLine
            Spacer(minLength: 0)
            numberText(size: heroSize)
            unitText
            if layout == .story || layout == .square {
                breakdownText
            }
            if showsWordmark { branding }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: frameAlignment(alignment))
        .padding(padding)
        .multilineTextAlignment(textAlignment(alignment))
    }

    private var polaroid: some View {
        VStack(spacing: 8) {
            ZStack {
                theme.background
                if let data = snapshot.backgroundImageData, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else if let remote = theme.definition.backgroundImage?.url,
                          let data = RemoteImageStore.data(for: remote),
                          let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Text(snapshot.emoji ?? "🌷")
                        .font(.system(size: layout == .small ? 36 : 54))
                }
            }
            .aspectRatio(1.15, contentMode: .fit)
            .clipped()
            roleText(snapshot.title, role: .title, base: layout == .small ? 13 : 16, color: theme.foreground)
                .lineLimit(1)
            numberText(size: layout == .small ? 34 : 48)
                .foregroundStyle(theme.foreground)
            unitText
                .foregroundStyle(theme.muted)
        }
        .padding(theme.chrome.padding)
        .background(theme.surface)
        .padding(layout == .small ? 8 : 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var calendarCard: some View {
        VStack(spacing: 0) {
            Text(monthTitle)
                .font(theme.style(.label).font(base: layout == .small ? 11 : 13))
                .textCase(theme.style(.label).uppercased ? .uppercase : nil)
                .tracking(theme.style(.label).tracking)
                .frame(maxWidth: .infinity)
                .padding(.vertical, layout == .small ? 6 : 8)
                .background(theme.accent)
                .foregroundStyle(theme.onAccent)
            if showsMonthGrid {
                monthGrid
                    .padding(.horizontal, 8)
                    .padding(.top, 6)
            }
            Spacer(minLength: 0)
            numberText(size: showsMonthGrid ? heroSize * 0.72 : heroSize)
            unitText
            roleText(snapshot.title, role: .title, base: 14, color: textColor)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
            Spacer(minLength: 0)
            if showsWordmark { branding.padding(.bottom, 8) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var showsMonthGrid: Bool {
        switch layout {
        case .medium, .square, .story: true
        default: false
        }
    }

    private var monthGrid: some View {
        let days = monthDays
        let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)
        return LazyVGrid(columns: columns, spacing: 2) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                Text(day.map(String.init) ?? "")
                    .font(.system(size: layout == .story ? 14 : 8, weight: day == markedDay ? .bold : .regular))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 1)
                    .background {
                        if day == markedDay {
                            Circle().fill(theme.accent)
                        }
                    }
                    .foregroundStyle(day == markedDay ? theme.onAccent : secondaryColor)
            }
        }
        .accessibilityHidden(true)
    }

    private var markedDay: Int {
        calendar.component(.day, from: result.referenceDate)
    }

    private var monthDays: [Int?] {
        let date = result.referenceDate
        guard let range = calendar.range(of: .day, in: .month, for: date),
              let start = calendar.date(from: calendar.dateComponents([.year, .month], from: date)) else {
            return []
        }
        let weekday = calendar.component(.weekday, from: start)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        return Array(repeating: nil, count: leading) + Array(range)
    }

    private var poster: some View {
        VStack(alignment: alignment, spacing: 6) {
            roleText(snapshot.title, role: .title, base: layout == .small ? 12 : 15, color: textColor)
                .lineLimit(2)
            Spacer(minLength: 0)
            numberText(size: heroSize * 1.05)
            unitText
            if showsWordmark { branding }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: frameAlignment(alignment))
        .padding(padding)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(theme.accent)
                .frame(width: layout == .small ? 6 : 8)
        }
    }

    private var progressCard: some View {
        VStack(alignment: alignment, spacing: 8) {
            titleLine
            Spacer(minLength: 0)
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: alignment, spacing: 2) {
                    numberText(size: theme.chrome.progressStyle == .ring ? heroSize * 0.82 : heroSize)
                    unitText
                }
                if theme.chrome.progressStyle == .ring {
                    progressRing
                        .frame(width: layout == .small ? 36 : 48, height: layout == .small ? 36 : 48)
                }
            }
            if theme.chrome.progressStyle != .ring {
                progressBar
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: frameAlignment(alignment))
        .padding(padding)
    }

    private var neon: some View {
        VStack(alignment: alignment, spacing: 4) {
            titleLine
            Spacer(minLength: 0)
            numberText(size: heroSize)
                .foregroundStyle(theme.accent)
                .shadow(color: isAccented ? .clear : theme.accent.opacity(0.9), radius: 10)
                .shadow(color: isAccented ? .clear : theme.accent.opacity(0.45), radius: 18)
            unitText
            if showsWordmark { branding }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: frameAlignment(alignment))
        .padding(padding)
    }

    private var progressFraction: Double {
        DateMath.progress(from: snapshot.createdAt, to: result.referenceDate, now: now)
    }

    private var progressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(secondaryColor.opacity(0.25))
                Capsule()
                    .fill(theme.accent)
                    .frame(width: max(8, geometry.size.width * progressFraction))
            }
        }
        .frame(height: 8)
        .accessibilityLabel(String(localized: "Progress"))
    }

    private var progressRing: some View {
        ZStack {
            Circle().stroke(secondaryColor.opacity(0.25), lineWidth: 5)
            Circle()
                .trim(from: 0, to: progressFraction)
                .stroke(theme.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityLabel(String(localized: "Progress"))
    }

    private var inline: some View {
        Text(inlineLine)
            .font(theme.style(.value).font(base: 15))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private var circular: some View {
        VStack(spacing: 0) {
            Text(CountCopy.heroNumber(result))
                .font(theme.style(.value).font(base: 18))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .contentTransition(.numericText())
            Text(CountCopy.shortUnit(result: result))
                .font(theme.style(.label).font(base: 9))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            roleText(titleLabel, role: .title, base: 16, color: textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(CountCopy.heroNumber(result)) \(CountCopy.unitText(result: result, category: snapshot.category))")
                .font(theme.style(.label).font(base: 12))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var row: some View {
        HStack(spacing: 8) {
            Text(snapshot.emoji ?? "•")
                .font(.body)
            roleText(snapshot.title, role: .title, base: 15, color: textColor)
                .lineLimit(1)
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 0) {
                Text(CountCopy.heroNumber(result))
                    .font(theme.style(.value).font(base: 20))
                    .contentTransition(.numericText())
                Text(CountCopy.shortUnit(result: result))
                    .font(theme.style(.label).font(base: 11))
            }
        }
    }

    private var titleLine: some View {
        roleText(titleLabel, role: .title, base: layout == .small ? 13 : 15, color: secondaryColor)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
    }

    private var titleLabel: String {
        if let emoji = snapshot.emoji, !emoji.isEmpty {
            return "\(emoji)  \(snapshot.title)"
        }
        return snapshot.title
    }

    private func numberText(size: CGFloat) -> some View {
        Group {
            if result.showsLiveTimer {
                Text(result.referenceDate, style: .timer)
                    .monospacedDigit()
            } else {
                Text(display(CountCopy.heroNumber(result), role: .value))
                    .contentTransition(.numericText())
            }
        }
        .font(theme.style(.value).font(base: min(size * typeScale, size * 1.35)))
        .tracking(theme.style(.value).tracking)
        .lineLimit(1)
        .minimumScaleFactor(0.3)
        .widgetAccentable()
    }

    private var unitText: some View {
        roleText(
            result.showsLiveTimer
                ? String(localized: "remaining")
                : CountCopy.unitText(result: result, category: snapshot.category),
            role: .label,
            base: layout == .small ? 12 : 14,
            color: secondaryColor
        )
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private var breakdownText: some View {
        Text(CountCopy.breakdown(result))
            .font(theme.style(.label).font(base: 14))
            .foregroundStyle(secondaryColor)
            .multilineTextAlignment(.center)
            .lineLimit(2)
    }

    private var showsWordmark: Bool {
        showsBranding || theme.chrome.showWatermark
    }

    private var branding: some View {
        Text("DaysLeft")
            .font(.system(size: layout == .small ? 11 : 15, weight: .semibold, design: .rounded))
            .opacity(0.8)
            .padding(.top, 4)
    }

    private func roleText(_ string: String, role: TypeRole, base: CGFloat, color: Color) -> some View {
        Text(display(string, role: role))
            .font(theme.style(role).font(base: base))
            .tracking(theme.style(role).tracking)
            .foregroundStyle(theme.color(for: role, fallback: color))
    }

    private func display(_ string: String, role: TypeRole) -> String {
        theme.style(role).uppercased ? string.uppercased() : string
    }

    private var inlineLine: String {
        let prefix = snapshot.emoji.map { "\($0) " } ?? ""
        return "\(prefix)\(snapshot.title) · \(CountCopy.heroNumber(result)) \(CountCopy.shortUnit(result: result))"
    }

    private var monthTitle: String {
        let symbols = calendar.monthSymbols
        let month = calendar.component(.month, from: result.referenceDate)
        guard month >= 1, month <= symbols.count else { return "" }
        return symbols[month - 1]
    }

    private var padding: CGFloat {
        let base = CGFloat(theme.chrome.padding)
        switch layout {
        case .story: return max(base * 2, 28)
        case .square: return max(base * 1.5, 20)
        case .small: return min(max(base, 12), 18)
        default: return base
        }
    }

    private func frameAlignment(_ alignment: HorizontalAlignment) -> Alignment {
        switch alignment {
        case .center: .center
        case .trailing: .trailing
        default: .leading
        }
    }

    private func textAlignment(_ alignment: HorizontalAlignment) -> TextAlignment {
        switch alignment {
        case .center: .center
        case .trailing: .trailing
        default: .leading
        }
    }
}

#Preview("Themes") {
    let sample = EventSnapshot.gallerySamples()[0]
    let themes = BundledCatalog.snapshot().templates.map(Theme.init)
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
            ForEach(themes) { theme in
                CountdownView(snapshot: sample, theme: theme, layout: .small)
                    .frame(height: 170)
                    .background(ThemeBackdrop(theme: theme, imageData: nil))
                    .themeChrome(theme)
            }
        }
        .padding()
    }
}
