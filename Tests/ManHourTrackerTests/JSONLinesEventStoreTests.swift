import Foundation
import Testing
@testable import ManHourTracker

@Suite("JSONLinesEventStore")
struct JSONLinesEventStoreTests {
    @Test("读取时会跳过坏行并备份原文件")
    func skipsCorruptedLinesAndCreatesBackup() throws {
        let tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: tempDirectory)
        }

        let fileURL = tempDirectory.appendingPathComponent("events.jsonl")
        let validStart = #"{"timestamp":"2026-03-12T09:00:00Z","source":"menu","id":"0B2FCD0B-6819-4E67-A03B-E3DADB8A9E58","type":"start"}"#
        let invalidLine = #"{"timestamp":"broken""#
        let validEnd = #"{"timestamp":"2026-03-12T10:00:00Z","source":"menu","id":"E8FABB9D-0A1D-44A2-B494-D5572C2F4E9E","type":"end"}"#
        try ([validStart, invalidLine, validEnd].joined(separator: "\n") + "\n")
            .data(using: .utf8)?
            .write(to: fileURL)

        let store = JSONLinesEventStore(fileURL: fileURL)
        let result = try store.loadEvents()

        #expect(result.events.count == 2)
        #expect(result.warningMessage != nil)

        let backupFiles = try FileManager.default.contentsOfDirectory(at: tempDirectory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.contains("events.corrupted-") }
        #expect(!backupFiles.isEmpty)

        let rewrittenContents = try String(contentsOf: fileURL)
        #expect(!rewrittenContents.contains(invalidLine))
    }
}
