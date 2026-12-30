import Foundation
import Network

/// Codex Usage Bar's local widget service sends one JSON object and closes the stream.
/// No account credentials or request body are sent. All callbacks run on the main queue.
final class Bridge {
    private static let ports: [NWEndpoint.Port] = [51872, 51873, 51874]
    private static let limit = 64 * 1024
    private var connection: NWConnection?
    private var bytes = Data()
    private var index = 0
    private let completion: (Reading) -> Void

    private init(completion: @escaping (Reading) -> Void) {
        self.completion = completion
    }

    static func load(completion: @escaping (Reading) -> Void) {
        Bridge(completion: completion).next()
    }

    private func next() {
        guard index < Self.ports.count else {
            completion(Reading(remaining: nil, reset: nil, status: "Brak danych"))
            return
        }
        bytes.removeAll(keepingCapacity: true)
        let config = NWParameters.tcp
        config.requiredInterfaceType = .loopback
        let stream = NWConnection(host: .ipv4(.loopback), port: Self.ports[index], using: config)
        index += 1
        connection = stream
        stream.start(queue: .main)
        receive(stream)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            self?.finish(stream, reading: nil)
        }
    }

    private func receive(_ stream: NWConnection) {
        stream.receive(minimumIncompleteLength: 1, maximumLength: Self.limit + 1 - bytes.count) {
            [self] data, _, eof, error in
            guard connection === stream else { return }
            if let data { bytes.append(data) }
            if error != nil || bytes.count > Self.limit {
                finish(stream, reading: nil)
            } else if eof {
                let reading = bytes.isEmpty ? nil : Reading.decode(bytes, now: Date())
                finish(stream, reading: reading)
            } else {
                receive(stream)
            }
        }
    }

    private func finish(_ stream: NWConnection, reading: Reading?) {
        guard connection === stream else { return }
        connection = nil
        stream.cancel()
        if let reading { completion(reading) }
        else { next() }
    }
}
