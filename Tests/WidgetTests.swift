import Foundation
import WidgetKit

@main
struct WidgetTests {
    static func main() {
        let now = Date(timeIntervalSinceReferenceDate: 820_000_000)
        func schedule(after seconds: TimeInterval?, status: String? = nil) -> Timeline<RingEntry> {
            let reset = seconds.map { now.addingTimeInterval($0) }
            let reading = Reading(remaining: reset == nil ? nil : 76, reset: reset, status: status)
            return RingProvider.timeline(for: reading, now: now)
        }

        let fresh = schedule(after: 3600)
        precondition(fresh.entries.map { $0.date.timeIntervalSince(now) } == [0, 1200, 3600])
        precondition(fresh.entries[0].reading.remaining == 76 && fresh.entries[0].reading.status == nil)
        precondition(fresh.entries[1].reading.status == "Dane nieaktualne")
        precondition(fresh.entries[2].reading.remaining == nil)
        precondition(fresh.policy == .after(now.addingTimeInterval(300)))
        precondition(schedule(after: 1200).entries.count == 2)
        precondition(schedule(after: 3600, status: "Dane nieaktualne").entries.count == 2)
        let soon = schedule(after: 60)
        precondition(soon.policy == .after(now.addingTimeInterval(60)))
        precondition(soon.entries.last?.reading.remaining == nil)
        precondition(schedule(after: 0).entries.first?.reading.remaining == nil)
        precondition(schedule(after: nil, status: "Brak danych").entries.count == 1)
        print("Widget timeline tests passed")
    }
}
