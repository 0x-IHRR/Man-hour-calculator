import SwiftUI

struct WeeklySummaryView: View {
    let summary: WeeklySummary

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("本周汇总")
                        .font(.system(size: 15, weight: .semibold))
                    Text(weekRangeText)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(DurationText.long(summary.totalDuration))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }

            VStack(spacing: 8) {
                ForEach(summary.dailyBuckets, id: \.date) { bucket in
                    dayRow(bucket)
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var weekRangeText: String {
        "\(DateText.weekRangeFormatter.string(from: summary.weekStart)) - \(DateText.weekRangeFormatter.string(from: summary.weekEnd))"
    }

    private func dayRow(_ bucket: DailyBucket) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(DateText.weekdayFormatter.string(from: bucket.date)) \(DateText.monthDayFormatter.string(from: bucket.date))")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Text(DurationText.long(bucket.totalDuration))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(bucket.totalDuration > 0 ? .primary : .secondary)
                    .monospacedDigit()
            }

            if bucket.segments.isEmpty {
                Text("暂无记录")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(bucket.segments) { segment in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(DateText.timeFormatter.string(from: segment.startAt)) - \(DateText.timeFormatter.string(from: segment.endAt))")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .monospacedDigit()

                            Text(DurationText.compact(segment.duration))
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            if let badgeTitle = segment.endReason.badgeTitle {
                                Text(badgeTitle)
                                    .font(.system(size: 9, weight: .semibold))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor.opacity(0.12), in: Capsule(style: .continuous))
                            }

                            Spacer()
                        }
                        .lineLimit(1)
                        .foregroundStyle(.primary)
                    }
                }
            }
        }
        .padding(10)
        .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
