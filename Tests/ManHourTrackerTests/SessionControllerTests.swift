import Foundation
import Testing
@testable import ManHourTracker

@Suite("SessionController")
struct SessionControllerTests {
    @MainActor
    @Test("重复开始或结束不会产生脏数据")
    func ignoresDuplicateTransitions() {
        let clock = TestClock(dates: [
            makeDate("2026-03-09T09:00:00Z"),
            makeDate("2026-03-09T09:05:00Z"),
            makeDate("2026-03-09T18:00:00Z"),
            makeDate("2026-03-09T18:05:00Z")
        ])
        let store = InMemoryEventStore()
        let controller = SessionController(store: store, clock: clock.next)

        controller.start(source: .menu)
        controller.start(source: .menu)
        controller.stop(source: .menu, reason: .manual)
        controller.stop(source: .menu, reason: .manual)

        #expect(controller.events.count == 2)
        #expect(controller.currentSessionStart == nil)
        #expect(controller.events.map(\.type) == [.start, .end])
    }

    @MainActor
    @Test("启动时会自动补齐未结束会话")
    func recoversDanglingSessionOnLaunch() {
        let store = InMemoryEventStore(events: [
            WorkEvent(
                timestamp: makeDate("2026-03-09T09:00:00Z"),
                type: .start,
                source: .menu
            )
        ])
        let clock = TestClock(dates: [
            makeDate("2026-03-09T10:00:00Z")
        ])

        let controller = SessionController(store: store, clock: clock.next)

        #expect(controller.events.count == 2)
        #expect(controller.currentSessionStart == nil)
        #expect(controller.events.last?.type == .autoEnd)
        #expect(controller.events.last?.note == "Recovered on launch")
    }

    @MainActor
    @Test("可以撤销最后一条记录")
    func removesLastEvent() {
        let store = InMemoryEventStore(events: [
            WorkEvent(timestamp: makeDate("2026-03-09T09:00:00Z"), type: .start, source: .menu),
            WorkEvent(timestamp: makeDate("2026-03-09T10:00:00Z"), type: .end, source: .menu)
        ])
        let controller = SessionController(store: store, clock: { makeDate("2026-03-09T10:30:00Z") })

        controller.removeLastEvent()

        #expect(controller.events.count == 1)
        #expect(controller.currentSessionStart == makeDate("2026-03-09T09:00:00Z"))
        #expect(store.events.count == 1)
    }
}

private final class InMemoryEventStore: WorkEventStore {
    private(set) var events: [WorkEvent]

    init(events: [WorkEvent] = []) {
        self.events = events
    }

    func loadEvents() throws -> EventLoadResult {
        EventLoadResult(events: events, warningMessage: nil)
    }

    func append(_ event: WorkEvent) throws {
        events.append(event)
    }

    func replaceAll(with events: [WorkEvent]) throws {
        self.events = events
    }
}

private final class TestClock {
    private let dates: [Date]
    private var index = 0

    init(dates: [Date]) {
        self.dates = dates
    }

    func next() -> Date {
        let safeIndex = min(index, dates.count - 1)
        defer {
            index += 1
        }
        return dates[safeIndex]
    }
}

private func makeDate(_ string: String) -> Date {
    ISO8601DateFormatter().date(from: string)!
}
