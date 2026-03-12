import Foundation

struct ReportService {
    let calendar: Calendar

    init(calendar: Calendar = .mondayFirst) {
        self.calendar = calendar
    }

    func currentWeekSummary(events: [WorkEvent], now: Date = .now) -> WeeklySummary {
        let weekStart = calendar.startOfWeek(containing: now) ?? calendar.startOfDay(for: now)
        let weekBoundary = calendar.date(byAdding: .day, value: 7, to: weekStart) ?? now
        let sessions = sessions(from: events, includeOpenSessionEndingAt: now)
        var builders = (0..<7).map { offset in
            DailyBucketBuilder(
                date: calendar.date(byAdding: .day, value: offset, to: weekStart) ?? weekStart
            )
        }

        for session in sessions {
            let clippedStart = max(session.startAt, weekStart)
            let clippedEnd = min(session.endAt, weekBoundary)

            guard clippedStart < clippedEnd else {
                continue
            }

            var cursor = clippedStart
            while cursor < clippedEnd {
                let dayStart = calendar.startOfDay(for: cursor)
                let nextDayStart = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? clippedEnd
                let segmentEnd = min(clippedEnd, nextDayStart)
                let dayOffset = calendar.dateComponents([.day], from: weekStart, to: dayStart).day ?? -1

                if builders.indices.contains(dayOffset) {
                    builders[dayOffset].segments.append(
                        WorkSessionSegment(
                            parentSessionID: session.id,
                            startAt: cursor,
                            endAt: segmentEnd,
                            endReason: session.endReason
                        )
                    )
                }

                cursor = segmentEnd
            }
        }

        let dailyBuckets = builders.map { builder in
            let sortedSegments = builder.segments.sorted { $0.startAt < $1.startAt }
            let totalDuration = sortedSegments.reduce(0) { $0 + $1.duration }
            return DailyBucket(date: builder.date, totalDuration: totalDuration, segments: sortedSegments)
        }

        return WeeklySummary(
            weekStart: weekStart,
            weekEnd: weekBoundary.addingTimeInterval(-1),
            totalDuration: dailyBuckets.reduce(0) { $0 + $1.totalDuration },
            dailyBuckets: dailyBuckets
        )
    }

    func latestRecoveredSession(in events: [WorkEvent]) -> WorkSession? {
        sessions(from: events).last(where: \.endReason.isRecoveredOnLaunch)
    }

    func sessions(from events: [WorkEvent], includeOpenSessionEndingAt now: Date? = nil) -> [WorkSession] {
        var sessions: [WorkSession] = []
        var openStartEvent: WorkEvent?

        for event in events.sorted(by: WorkEvent.sortAscending) {
            switch event.type {
            case .start:
                if openStartEvent == nil {
                    openStartEvent = event
                }
            case .end, .autoEnd:
                guard let startEvent = openStartEvent else {
                    continue
                }

                let endReason: WorkSessionEndReason
                switch event.type {
                case .end:
                    endReason = .manual
                case .autoEnd:
                    let recoveredOnLaunch = event.note == "Recovered on launch"
                    let note = recoveredOnLaunch ? "应用重启后自动补齐结束时间" : (event.note ?? "自动结束")
                    endReason = .automatic(note: note, recoveredOnLaunch: recoveredOnLaunch)
                case .start:
                    continue
                }

                sessions.append(
                    WorkSession(
                        id: startEvent.id,
                        startAt: startEvent.timestamp,
                        endAt: event.timestamp,
                        endReason: endReason
                    )
                )
                openStartEvent = nil
            }
        }

        if let openStartEvent, let now, now > openStartEvent.timestamp {
            sessions.append(
                WorkSession(
                    id: openStartEvent.id,
                    startAt: openStartEvent.timestamp,
                    endAt: now,
                    endReason: .inProgress
                )
            )
        }

        return sessions
    }
}

private struct DailyBucketBuilder {
    let date: Date
    var segments: [WorkSessionSegment] = []
}

private extension WorkEvent {
    static func sortAscending(lhs: WorkEvent, rhs: WorkEvent) -> Bool {
        if lhs.timestamp == rhs.timestamp {
            return lhs.id.uuidString < rhs.id.uuidString
        }
        return lhs.timestamp < rhs.timestamp
    }
}
