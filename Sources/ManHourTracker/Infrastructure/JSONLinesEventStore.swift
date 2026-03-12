import Foundation

struct EventLoadResult {
    let events: [WorkEvent]
    let warningMessage: String?
}

protocol WorkEventStore {
    func loadEvents() throws -> EventLoadResult
    func append(_ event: WorkEvent) throws
    func replaceAll(with events: [WorkEvent]) throws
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

    func loadEvents() throws -> EventLoadResult {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return EventLoadResult(events: [], warningMessage: nil)
        }

        let data = try Data(contentsOf: fileURL)
        guard !data.isEmpty else {
            return EventLoadResult(events: [], warningMessage: nil)
        }

        let lines = String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline)
        var validEvents: [WorkEvent] = []
        var hasCorruptedLines = false

        for line in lines {
            do {
                validEvents.append(try decoder.decode(WorkEvent.self, from: Data(line.utf8)))
            } catch {
                hasCorruptedLines = true
            }
        }

        validEvents.sort(by: WorkEvent.sortAscending)

        guard hasCorruptedLines else {
            return EventLoadResult(events: validEvents, warningMessage: nil)
        }

        let warningMessage: String
        do {
            let backupURL = backupURLForCorruptedFile()
            try FileManager.default.copyItem(at: fileURL, to: backupURL)
            try replaceAll(with: validEvents)
            warningMessage = "检测到损坏记录，已跳过异常行并备份原文件。"
        } catch {
            warningMessage = "检测到损坏记录，已跳过异常行，但原文件备份失败：\(error.localizedDescription)"
        }

        return EventLoadResult(events: validEvents, warningMessage: warningMessage)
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

    func replaceAll(with events: [WorkEvent]) throws {
        try ensureParentDirectoryExists()
        let data = try serializedData(for: events)
        try data.write(to: fileURL, options: .atomic)
    }

    private func ensureParentDirectoryExists() throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func serializedData(for events: [WorkEvent]) throws -> Data {
        var data = Data()
        for event in events.sorted(by: WorkEvent.sortAscending) {
            var line = try encoder.encode(event)
            line.append(0x0A)
            data.append(line)
        }
        return data
    }

    private func backupURLForCorruptedFile() -> URL {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withDashSeparatorInDate, .withColonSeparatorInTime]
        let timestamp = formatter.string(from: Date()).replacingOccurrences(of: ":", with: "-")
        return fileURL.deletingPathExtension().appendingPathExtension("corrupted-\(timestamp).jsonl")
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
