import Foundation

@main
struct ReadingTests {
    private static let now = Date(timeIntervalSinceReferenceDate: 820_000_000)
    private static let renewal = now.addingTimeInterval(2 * 86_400)

    private static func payload(
        subscription: String = "codex",
        snapshotSubscription: String = "codex",
        detailsSubscription: String? = "codex",
        minutes: Int = 10_080,
        used: Double = 32.5,
        reset: Date? = renewal,
        age: TimeInterval = 30
    ) throws -> Data {
        let timestamp = now.addingTimeInterval(-age).timeIntervalSinceReferenceDate
        var snapshot: [String: Any] = [
            "subscriptionID": snapshotSubscription,
            "updatedAt": timestamp,
            "windowDurationMinutes": minutes,
            "usedPercent": used
        ]
        if let reset {
            snapshot["resetsAt"] = reset.timeIntervalSinceReferenceDate
        }
        var body: [String: Any] = [
            "subscriptionID": subscription,
            "publishedAt": timestamp,
            "snapshot": snapshot
        ]
        if let detailsSubscription {
            body["details"] = ["subscriptionID": detailsSubscription, "availability": "available"]
        }
        return try JSONSerialization.data(withJSONObject: body)
    }

    private static func checkValid(_ data: Data, remaining: Double, line: UInt = #line) {
        let reading = Reading.decode(data, now: now)
        precondition(reading.remaining == remaining, "Wrong remaining percentage", line: line)
        precondition(reading.reset == renewal, "Wrong renewal date", line: line)
        precondition(reading.status == nil, "Unexpected status on fresh data", line: line)
    }

    private static func checkRejected(_ data: Data, line: UInt = #line) {
        let reading = Reading.decode(data, now: now)
        precondition(reading.remaining == nil, "Invalid data exposed a percentage", line: line)
        let status = reading.status?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        precondition(!status.isEmpty, "Missing explanation for unavailable data", line: line)
    }

    static func main() throws {
        try checkValid(payload(), remaining: 67.5)
        try checkValid(payload(detailsSubscription: nil), remaining: 67.5)
        try checkValid(payload(used: 0), remaining: 100)
        try checkValid(payload(used: 100), remaining: 0)

        try checkRejected(payload(subscription: "kimi"))
        try checkRejected(payload(snapshotSubscription: "kimi"))
        try checkRejected(payload(detailsSubscription: "kimi"))
        try checkRejected(payload(minutes: 300))
        try checkRejected(payload(reset: nil))
        try checkRejected(payload(reset: now.addingTimeInterval(-1)))
        try checkRejected(payload(used: -0.5))
        try checkRejected(payload(used: 100.5))
        checkRejected(Data("{".utf8))

        let stale = Reading.decode(try payload(age: 15 * 60 + 1), now: now)
        precondition(stale.remaining == 67.5, "Stale reading lost the remaining percentage")
        precondition(stale.reset == renewal, "Stale reading lost the renewal date")
        precondition(stale.status != nil, "Stale reading needs a warning")
        print("Reading tests passed")
    }
}
