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
        if snapshot.backgroundImageData != nil && theme.numberStyle != .polaroid { return true }
        return theme.prefersLightText
    }

    private var textColor: Color {
        if isAccented { return .primary }
        if usesLightText { return .white }
        return theme.primary
    }

    private var secondaryColor: Color {
        if isAccented { return .secondary }
        if usesLightText { return .white.opacity(0.82) }
        return theme.secondary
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
            switch theme.numberStyle {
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
                stack(alignment: .center, size: heroSize, weight: .semibold)
            case .minimal:
                stack(alignment: .leading, size: heroSize, weight: .light)
            }
        }
    }

    private var heroSize: CGFloat {
        switch layout {
        case .story: 132
        case .square: 96
        case .medium: 64
        case .small: 52
        default: 56
        }
    }

    private func stack(alignment: HorizontalAlignment, size: CGFloat, weight: Font.Weight) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            titleLine
            Spacer(minLength: 0)
            numberText(size: size, weight: weight)
            unitText
            if layout == .story || layout == .square {
                breakdownText
                if showsBranding { branding }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment == .center ? .center : .leading)
        .padding(padding)
        .multilineTextAlignment(alignment == .center ? .center : .leading)
    }

    private var polaroid: some View {
        VStack(spacing: 8) {
            ZStack {
                Color(hex: "E7D5C4")
                if let data = snapshot.backgroundImageData, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Text(snapshot.emoji ?? "🌷")
                        .font(.system(size: layout == .small ? 36 : 54))
                }
            }
            .aspectRatio(1.2, contentMode: .fit)
            .clipped()
            Text(snapshot.title)
                .font(.system(.subheadline, design: .serif))
                .lineLimit(1)
                .foregroundStyle(Color(hex: "1C1917"))
            numberText(size: layout == .small ? 34 : 48, weight: .bold)
                .foregroundStyle(Color(hex: "1C1917"))
            unitText
                .foregroundStyle(Color(hex: "78716C"))
        }
        .padding(12)
        .background(Color(hex: "FFFEFB"))
        .padding(layout == .small ? 8 : 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var calendarCard: some View {
        VStack(spacing: 0) {
            Text(monthTitle)
                .font(.system(.caption, design: .serif).weight(.bold))
                .textCase(.uppercase)
                .tracking(2)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(theme.accent)
                .foregroundStyle(.white)
            Spacer(minLength: 0)
            numberText(size: heroSize, weight: .bold)
            unitText
            Text(snapshot.title)
                .font(.system(.footnote, design: .serif))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var poster: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(snapshot.title.uppercased())
                .font(.system(.caption, design: .default).weight(.bold))
                .tracking(2)
                .lineLimit(2)
            Spacer(minLength: 0)
            numberText(size: heroSize * 1.15, weight: .black)
            unitText
                .textCase(.uppercase)
                .tracking(1)
            if showsBranding { branding }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(padding)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(theme.accent)
                .frame(width: 8)
        }
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            titleLine
            Spacer(minLength: 0)
            numberText(size: heroSize, weight: .bold)
            unitText
            progressBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(padding)
    }

    private var neon: some View {
        VStack(alignment: .leading, spacing: 4) {
            titleLine
            Spacer(minLength: 0)
            numberText(size: heroSize, weight: .bold)
                .foregroundStyle(theme.accent)
                .shadow(color: isAccented ? .clear : theme.accent.opacity(0.9), radius: 10)
                .shadow(color: isAccented ? .clear : Color(hex: "FF4DCE").opacity(0.45), radius: 18)
            unitText
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(padding)
    }

    private var progressBar: some View {
        let fraction = DateMath.progress(from: snapshot.createdAt, to: result.referenceDate, now: now)
        return GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.18))
                Capsule()
                    .fill(theme.accent)
                    .frame(width: max(8, geometry.size.width * fraction))
            }
        }
        .frame(height: 8)
        .accessibilityLabel(String(localized: "Progress"))
    }

    private var inline: some View {
        Text(inlineLine)
            .font(.system(.body, design: theme.font.design).weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private var circular: some View {
        VStack(spacing: 0) {
            Text(CountCopy.heroNumber(result))
                .font(.system(size: 20, weight: .bold, design: theme.font.design))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .contentTransition(.numericText())
            Text(CountCopy.shortUnit(result: result))
                .font(.system(size: 9, weight: .medium, design: theme.font.design))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titleLabel)
                .font(.system(.headline, design: theme.font.design))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(CountCopy.heroNumber(result)) \(CountCopy.unitText(result: result, category: snapshot.category))")
                .font(.system(.caption, design: theme.font.design))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var row: some View {
        HStack(spacing: 8) {
            Text(snapshot.emoji ?? "•")
                .font(.body)
            Text(snapshot.title)
                .font(.system(.subheadline, design: theme.font.design).weight(.semibold))
                .lineLimit(1)
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 0) {
                Text(CountCopy.heroNumber(result))
                    .font(.system(.title3, design: theme.font.design).weight(.bold))
                    .contentTransition(.numericText())
                Text(CountCopy.shortUnit(result: result))
                    .font(.system(.caption2, design: theme.font.design))
            }
        }
    }

    private var titleLine: some View {
        Text(titleLabel)
            .font(.system(.subheadline, design: theme.font.design).weight(.medium))
            .foregroundStyle(secondaryColor)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
    }

    private var titleLabel: String {
        if let emoji = snapshot.emoji, !emoji.isEmpty {
            return "\(emoji)  \(snapshot.title)"
        }
        return snapshot.title
    }

    private func numberText(size: CGFloat, weight: Font.Weight) -> some View {
        Group {
            if result.showsLiveTimer {
                Text(result.referenceDate, style: .timer)
                    .monospacedDigit()
            } else {
                Text(CountCopy.heroNumber(result))
                    .contentTransition(.numericText())
            }
        }
        .font(.system(size: min(size * typeScale, size * 1.6), weight: weight, design: theme.font.design))
        .lineLimit(1)
        .minimumScaleFactor(0.3)
        .widgetAccentable()
    }

    private var unitText: some View {
        Text(result.showsLiveTimer
            ? String(localized: "remaining")
            : CountCopy.unitText(result: result, category: snapshot.category))
            .font(.system(.footnote, design: theme.font.design).weight(.medium))
            .foregroundStyle(secondaryColor)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private var breakdownText: some View {
        Text(CountCopy.breakdown(result))
            .font(.system(.footnote, design: theme.font.design))
            .foregroundStyle(secondaryColor)
            .multilineTextAlignment(.center)
            .lineLimit(2)
    }

    private var branding: some View {
        Text("DaysLeft")
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .opacity(0.8)
            .padding(.top, 8)
    }

    private var inlineLine: String {
        let prefix = snapshot.emoji.map { "\($0) " } ?? ""
        return "\(prefix)\(snapshot.title) · \(CountCopy.heroNumber(result)) \(CountCopy.shortUnit(result: result))"
    }

    private var monthTitle: String {
        let symbols = calendar.shortMonthSymbols
        let month = calendar.component(.month, from: result.referenceDate)
        guard month >= 1, month <= symbols.count else { return "" }
        return symbols[month - 1]
    }

    private var padding: CGFloat {
        switch layout {
        case .story: 36
        case .square: 28
        case .small: 14
        default: 16
        }
    }
}

#Preview("Themes") {
    let sample = EventSnapshot.gallerySamples()[0]
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
            ForEach(Theme.all) { theme in
                CountdownView(snapshot: sample, theme: theme, layout: .small)
                    .frame(height: 170)
                    .background(ThemeBackdrop(theme: theme, imageData: nil))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
        }
        .padding()
    }
}
