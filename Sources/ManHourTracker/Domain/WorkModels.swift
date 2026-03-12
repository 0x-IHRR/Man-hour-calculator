import Foundation

enum WorkEventType: String, Codable, Sendable {
    case start
    case end
    case autoEnd = "auto_end"
}

enum WorkEventSource: String, Codable, Sendable {
    case menu
    case hotkey
    case lifecycle
}

struct WorkEvent: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    let timestamp: Date
    let type: WorkEventType
    let source: WorkEventSource
    let note: String?

    init(
        id: UUID = UUID(),
        timestamp: Date,
        type: WorkEventType,
        source: WorkEventSource,
        note: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.type = type
        self.source = source
        self.note = note
    }
}

enum WorkStopReason: Equatable, Sendable {
    case manual
    case automatic(note: String)
}

enum WorkCommand: Sendable {
    case start
    case stop
    case toggle
}

protocol WorkCommandHandling: AnyObject {
    @MainActor
    func handle(_ command: WorkCommand, source: WorkEventSource)
}

enum WorkSessionEndReason: Equatable, Sendable {
    case manual
    case automatic(note: String, recoveredOnLaunch: Bool)
    case inProgress

    var badgeTitle: String? {
        switch self {
        case .manual:
            return nil
        case .automatic(_, let recoveredOnLaunch):
            return recoveredOnLaunch ? "启动补齐" : "自动结束"
        case .inProgress:
            return "进行中"
        }
    }

    var noteText: String? {
        switch self {
        case .manual:
            return nil
        case .automatic(let note, _):
            return note
        case .inProgress:
            return nil
        }
    }

    var isRecoveredOnLaunch: Bool {
        switch self {
        case .manual:
            return false
        case .automatic(_, let recoveredOnLaunch):
            return recoveredOnLaunch
        case .inProgress:
            return false
        }
    }
}

struct WorkSession: Identifiable, Equatable, Sendable {
    let id: UUID
    let startAt: Date
    let endAt: Date
    let endReason: WorkSessionEndReason

    var duration: TimeInterval {
        max(0, endAt.timeIntervalSince(startAt))
    }
}

struct WorkSessionSegment: Identifiable, Equatable, Sendable {
    let id: UUID
    let parentSessionID: UUID
    let startAt: Date
    let endAt: Date
    let endReason: WorkSessionEndReason

    init(
        id: UUID = UUID(),
        parentSessionID: UUID,
        startAt: Date,
        endAt: Date,
        endReason: WorkSessionEndReason
    ) {
        self.id = id
        self.parentSessionID = parentSessionID
        self.startAt = startAt
        self.endAt = endAt
        self.endReason = endReason
    }

    var duration: TimeInterval {
        max(0, endAt.timeIntervalSince(startAt))
    }
}

struct DailyBucket: Equatable, Sendable {
    let date: Date
    let totalDuration: TimeInterval
    let segments: [WorkSessionSegment]
}

struct WeeklySummary: Equatable, Sendable {
    let weekStart: Date
    let weekEnd: Date
    let totalDuration: TimeInterval
    let dailyBuckets: [DailyBucket]
}
