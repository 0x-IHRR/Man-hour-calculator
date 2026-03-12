import Foundation
import Observation

@MainActor
@Observable
final class SessionController {
    private let store: any WorkEventStore
    private let clock: () -> Date

    private(set) var events: [WorkEvent] = []
    private(set) var currentSessionStart: Date?
    var lastErrorMessage: String?

    init(
        store: any WorkEventStore,
        clock: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.clock = clock
        loadEvents()
        recoverOpenSessionIfNeeded()
    }

    var isRunning: Bool {
        currentSessionStart != nil
    }

    var canUndoLastEvent: Bool {
        !events.isEmpty
    }

    func start(source: WorkEventSource) {
        guard currentSessionStart == nil else {
            return
        }

        let event = WorkEvent(timestamp: clock(), type: .start, source: source)
        append(event)
    }

    func stop(source: WorkEventSource, reason: WorkStopReason) {
        guard currentSessionStart != nil else {
            return
        }

        let eventType: WorkEventType
        let note: String?

        switch reason {
        case .manual:
            eventType = .end
            note = nil
        case .automatic(let automaticNote):
            eventType = .autoEnd
            note = automaticNote
        }

        let event = WorkEvent(
            timestamp: clock(),
            type: eventType,
            source: source,
            note: note
        )
        append(event)
    }

    func removeLastEvent() {
        guard !events.isEmpty else {
            return
        }

        do {
            events.removeLast()
            try store.replaceAll(with: events)
            refreshState()
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "撤销失败：\(error.localizedDescription)"
            loadEvents()
        }
    }

    private func append(_ event: WorkEvent) {
        do {
            try store.append(event)
            events.append(event)
            events.sort(by: WorkEvent.sortAscending)
            refreshState()
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "写入工时记录失败：\(error.localizedDescription)"
        }
    }

    private func loadEvents() {
        do {
            let result = try store.loadEvents()
            events = result.events
            refreshState()
            lastErrorMessage = result.warningMessage
        } catch {
            events = []
            currentSessionStart = nil
            lastErrorMessage = "读取工时记录失败：\(error.localizedDescription)"
        }
    }

    private func refreshState() {
        var openStart: Date?

        for event in events {
            switch event.type {
            case .start:
                if openStart == nil {
                    openStart = event.timestamp
                }
            case .end, .autoEnd:
                if openStart != nil {
                    openStart = nil
                }
            }
        }

        currentSessionStart = openStart
    }

    private func recoverOpenSessionIfNeeded() {
        guard currentSessionStart != nil else {
            return
        }

        stop(
            source: .lifecycle,
            reason: .automatic(note: "Recovered on launch")
        )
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
