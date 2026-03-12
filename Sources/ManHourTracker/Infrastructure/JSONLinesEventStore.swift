import Foundation

protocol WorkEventStore {
    func loadEvents() throws -> [WorkEvent]
    func append(_ event: WorkEvent) throws
}

struct PersistencePaths {
    static let appDirectoryName = "ManHourTracker"
    static let eventsFileName = "events.jsonl"

    static func applicationSupportDirectory() throws -> URL {
        let baseDirectory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return baseDirectory.appendingPathComponent(appDirectoryName, isDirectory: true)
    }

    static func eventsFileURL() throws -> URL {
        try applicationSupportDirectory().appendingPathComponent(eventsFileName)
    }
}

final class JSONLinesEventStore: WorkEventStore {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = nil) {
        self.fileURL = (try? fileURL ?? PersistencePaths.eventsFileURL()) ?? URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("man_hour_tracker_events.jsonl")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func loadEvents() throws -> [WorkEvent] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }

        let data = try Data(contentsOf: fileURL)
        guard !data.isEmpty else {
            return []
        }

        return try String(decoding: data, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .map { line in
                try decoder.decode(WorkEvent.self, from: Data(line.utf8))
            }
            .sorted(by: WorkEvent.sortAscending)
    }

    func append(_ event: WorkEvent) throws {
        try ensureParentDirectoryExists()

        var line = try encoder.encode(event)
        line.append(0x0A)

        if FileManager.default.fileExists(atPath: fileURL.path) {
            let handle = try FileHandle(forWritingTo: fileURL)
            defer {
                try? handle.close()
            }
            try handle.seekToEnd()
            try handle.write(contentsOf: line)
        } else {
            try line.write(to: fileURL, options: .atomic)
        }
    }

    private func ensureParentDirectoryExists() throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }
}

private extension WorkEvent {
    static func sortAscending(lhs: WorkEvent, rhs: WorkEvent) -> Bool {
        if lhs.timestamp == rhs.timestamp {
            return lhs.id.uuidString < rhs.id.uuidString
        }
        return lhs.timestamp < rhs.timestamp
    }
}
