import SwiftUI
import WidgetKit

struct RingEntry: TimelineEntry {
    let date: Date
    let reading: Reading
}

struct RingProvider: TimelineProvider {
    func placeholder(in context: Context) -> RingEntry {
        let reset = Calendar(identifier: .gregorian).date(
            from: DateComponents(year: 2027, month: 5, day: 18, hour: 14, minute: 30)
        )
        return RingEntry(date: Date(), reading: Reading(remaining: 76, reset: reset, status: nil))
    }

    func getSnapshot(in context: Context, completion: @escaping (RingEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
        } else {
            Bridge.load { completion(RingEntry(date: Date(), reading: $0)) }
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RingEntry>) -> Void) {
        Bridge.load { completion(Self.timeline(for: $0, now: Date())) }
    }

    static func timeline(for reading: Reading, now: Date) -> Timeline<RingEntry> {
        // WidgetKit may defer a requested reload. Schedule both fallbacks in advance.
        let refresh = now.addingTimeInterval(5 * 60)
        let staleAt = now.addingTimeInterval(20 * 60)
        let expired = Reading(remaining: nil, reset: nil, status: "Czekam na dane")
        var entries = [RingEntry(date: now, reading: reading)]
        guard let reset = reading.reset else {
            return Timeline(entries: entries, policy: .after(refresh))
        }
        if reset <= now {
            return Timeline(entries: [RingEntry(date: now, reading: expired)], policy: .after(refresh))
        }
        if reading.status == nil, reading.remaining != nil, staleAt < reset {
            let stale = Reading(remaining: reading.remaining, reset: reset, status: "Dane nieaktualne")
            entries.append(RingEntry(date: staleAt, reading: stale))
        }
        entries.append(RingEntry(date: reset, reading: expired))
        return Timeline(entries: entries, policy: .after(min(refresh, reset)))
    }
}

private struct WeeklyRing: View {
    let reading: Reading
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = "d MMM, HH:mm"
        return formatter
    }()

    private var percentage: String {
        reading.remaining.map { "\(Int($0.rounded()))%" } ?? "—"
    }

    private var renewal: String {
        reading.reset.map { Self.formatter.string(from: $0) } ?? "—"
    }

    private var fullColor: Bool { mode == .fullColor && showsBackground }
    private var primary: Color { fullColor ? .white : .primary }
    private var secondary: Color { fullColor ? Color(white: 0.76) : .primary.opacity(0.75) }
    private var arc: Color {
        guard let value = reading.remaining, reading.status == nil else {
            return fullColor ? Color(white: 0.55) : .primary.opacity(0.55)
        }
        guard fullColor else { return .primary }
        if value < 15 { return Color(red: 1, green: 0.27, blue: 0.23) }
        if value < 30 { return Color(red: 1, green: 0.62, blue: 0.04) }
        return Color(red: 0.19, green: 0.82, blue: 0.35)
    }

    private var gauge: some View {
        ZStack {
            Circle()
                .stroke(fullColor ? Color(white: 0.16) : .primary.opacity(0.2), lineWidth: 12.5)
            if let remaining = reading.remaining, remaining > 0 {
                Circle()
                    .trim(from: 0, to: remaining / 100)
                    .stroke(arc, style: StrokeStyle(lineWidth: 12.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable(reading.status == nil)
            }
        }
        .frame(width: 186, height: 186)
    }

    private var content: some View {
        let warning = reading.status != nil && reading.remaining != nil
        return ZStack {
            HStack(spacing: 0) {
                Text("Codex").fontWeight(.bold).foregroundStyle(primary)
                Text(" · Limit tygodniowy").fontWeight(.semibold).foregroundStyle(secondary)
            }
            .font(.system(size: 22))
            .frame(width: 308)
            .offset(y: -138)

            gauge
            Text(verbatim: percentage)
                .font(.system(size: 50, weight: .bold))
                .foregroundStyle(primary)
                .frame(width: 154)
                .offset(y: warning ? -20 : -8)
            if reading.remaining != nil {
                Text("pozostało")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(secondary)
                    .offset(y: warning ? 15 : 30)
            }
            if let status = reading.status {
                Text(verbatim: status)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(secondary)
                    .frame(width: warning ? 128 : 146)
                    .offset(y: warning ? 39 : 26)
            }
            HStack(spacing: 6) {
                Image(systemName: "arrow.clockwise")
                    .resizable().scaledToFit()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(secondary)
                    .accessibilityHidden(true)
                Text(verbatim: "Odnowienie \(renewal)")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(primary)
            }
            .frame(width: 308)
            .offset(y: 132)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.68)
        .frame(width: 344, height: 344)
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            content
                .scaleEffect(min(size.width, size.height) / 344)
                .position(x: size.width / 2, y: size.height / 2)
        }
        .containerBackground(for: .widget) { Color(white: 0.055) }
        .accessibilityElement(children: .combine)
    }
}

#if !WIDGET_TESTS
@main
struct WeeklyRingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CodexRingWeekly", provider: RingProvider()) { entry in
            WeeklyRing(reading: entry.reading)
        }
        .configurationDisplayName("Codex Ring")
        .description("Pozostały limit tygodniowy Codexa oraz data i godzina odnowienia.")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}
#endif
