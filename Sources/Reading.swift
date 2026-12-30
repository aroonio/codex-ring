import Foundation

/// Only the fields used for the weekly display. Account and plan names stay out of the model.
private struct WidgetState: Decodable {
    struct Snapshot: Decodable {
        let subscriptionID: String
        let updatedAt: Date
        let windowDurationMinutes: Int
        let usedPercent: Double
        let resetsAt: Date
    }

    struct Details: Decodable {
        let subscriptionID: String
        let availability: String
    }

    let subscriptionID: String
    let snapshot: Snapshot
    let details: Details?
}

struct Reading {
    let remaining: Double?
    let reset: Date?
    let status: String?

    private static func missing(_ message: String) -> Self {
        Self(remaining: nil, reset: nil, status: message)
    }

    static func decode(_ data: Data, now: Date) -> Self {
        // The source uses Swift's default date encoding (seconds since 2001-01-01 UTC).
        guard let state = try? JSONDecoder().decode(WidgetState.self, from: data) else {
            return missing("Brak danych")
        }
        let snapshot = state.snapshot
        guard state.subscriptionID == "codex", snapshot.subscriptionID == "codex",
              state.details.map({ $0.subscriptionID == "codex" }) ?? true else {
            return missing("Wybierz Codex")
        }
        let age = now.timeIntervalSince(snapshot.updatedAt)
        guard snapshot.windowDurationMinutes == 7 * 24 * 60,
              (0...100).contains(snapshot.usedPercent), age >= -60 else {
            return missing("Brak danych")
        }
        guard snapshot.resetsAt > now else {
            return missing("Czekam na dane")
        }
        let stale = age > 15 * 60 || state.details.map({ $0.availability != "available" }) == true
        return Self(remaining: 100 - snapshot.usedPercent, reset: snapshot.resetsAt,
                    status: stale ? "Dane nieaktualne" : nil)
    }
}
