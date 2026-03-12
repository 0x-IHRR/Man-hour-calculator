import Foundation
import Testing
@testable import ManHourTracker

@Suite("ReportService")
struct ReportServiceTests {
    @Test("按周一到周日汇总并保留多段会话")
    func summarizesWeeklySessions() {
        let calendar = testCalendar()
        let service = ReportService(calendar: calendar)
        let events = [
            WorkEvent(timestamp: makeDate("2026-03-09T09:00:00Z"), type: .start, source: .menu),
            WorkEvent(timestamp: makeDate("2026-03-09T11:00:00Z"), type: .end, source: .menu),
            WorkEvent(timestamp: makeDate("2026-03-09T13:00:00Z"), type: .start, source: .menu),
            WorkEvent(timestamp: makeDate("2026-03-09T18:30:00Z"), type: .end, source: .menu),
            WorkEvent(timestamp: makeDate("2026-03-11T08:30:00Z"), type: .start, source: .menu),
            WorkEvent(timestamp: makeDate("2026-03-11T12:00:00Z"), type: .end, source: .menu)
        ]

        let summary = service.currentWeekSummary(
            events: events,
            now: makeDate("2026-03-12T10:00:00Z")
        )

        #expect(summary.dailyBuckets.count == 7)
        #expect(Int(summary.totalDuration) == 11 * 60 * 60)
        #expect(summary.dailyBuckets[0].segments.count == 2)
        #expect(Int(summary.dailyBuckets[0].totalDuration) == Int(7.5 * 60 * 60))
        #expect(Int(summary.dailyBuckets[2].totalDuration) == Int(3.5 * 60 * 60))
    }

    @Test("跨天会话会被切分到正确日期")
    func splitsCrossDaySession() {
        let calendar = testCalendar()
        let service = ReportService(calendar: calendar)
        let events = [
            WorkEvent(timestamp: makeDate("2026-03-10T23:00:00Z"), type: .start, source: .menu),
            WorkEvent(timestamp: makeDate("2026-03-11T01:00:00Z"), type: .autoEnd, source: .lifecycle, note: "系统锁屏时自动结束")
        ]

        let summary = service.currentWeekSummary(
            events: events,
            now: makeDate("2026-03-11T10:00:00Z")
        )

        #expect(Int(summary.dailyBuckets[1].totalDuration) == 60 * 60)
        #expect(Int(summary.dailyBuckets[2].totalDuration) == 60 * 60)
        #expect(summary.dailyBuckets[1].segments.count == 1)
        #expect(summary.dailyBuckets[2].segments.count == 1)
        #expect(summary.dailyBuckets[2].segments.first?.endReason.badgeTitle == "自动结束")
    }

    @Test("进行中的会话会实时计入本周汇总")
    func includesOpenSessionInWeeklySummary() {
        let calendar = testCalendar()
        let service = ReportService(calendar: calendar)
        let events = [
            WorkEvent(timestamp: makeDate("2026-03-12T09:00:00Z"), type: .start, source: .menu)
        ]

        let summary = service.currentWeekSummary(
            events: events,
            now: makeDate("2026-03-12T10:30:00Z")
        )

        #expect(Int(summary.totalDuration) == Int(1.5 * 60 * 60))
        #expect(summary.dailyBuckets[3].segments.count == 1)
        #expect(summary.dailyBuckets[3].segments.first?.endReason.badgeTitle == "进行中")
    }
}

private func testCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    calendar.locale = Locale(identifier: "en_US_POSIX")
    calendar.firstWeekday = 2
    calendar.minimumDaysInFirstWeek = 4
    return calendar
}

private func makeDate(_ string: String) -> Date {
    ISO8601DateFormatter().date(from: string)!
}
