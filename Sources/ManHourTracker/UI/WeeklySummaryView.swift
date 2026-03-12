import SwiftUI

struct WeeklySummaryView: View {
    let summary: WeeklySummary
    @State private var isExpanded = false
    @State private var isHeaderHovered = false

    private var visibleBuckets: [DailyBucket] {
        summary.dailyBuckets.filter { !$0.segments.isEmpty || $0.totalDuration > 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(alignment: .center, spacing: 8) {
                    Text("本周")
                        .font(.system(size: 14, weight: .semibold))

                    Spacer()

                    Text(DurationText.long(summary.totalDuration))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 2)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
                .background(
                    Color.white.opacity(isHeaderHovered ? 0.12 : 0),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .scaleEffect(isHeaderHovered ? 1.01 : 1)
            .animation(.easeOut(duration: 0.12), value: isHeaderHovered)
            .onHover { isHovered in
                isHeaderHovered = isHovered
            }

            if isExpanded {
                if visibleBuckets.isEmpty {
                    Text("暂无记录")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                } else {
                    VStack(spacing: 8) {
                        ForEach(visibleBuckets, id: \.date) { bucket in
                            dayRow(bucket)
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(
            .thinMaterial,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.26), lineWidth: 1)
        )
    }

    private func dayRow(_ bucket: DailyBucket) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(DateText.weekdayFormatter.string(from: bucket.date)) \(DateText.monthDayFormatter.string(from: bucket.date))")
                    .font(.system(size: 10, weight: .semibold))
                Spacer()
                Text(DurationText.long(bucket.totalDuration))
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(bucket.totalDuration > 0 ? .primary : .secondary)
                    .monospacedDigit()
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(bucket.segments) { segment in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(DateText.timeFormatter.string(from: segment.startAt)) - \(DateText.timeFormatter.string(from: segment.endAt))")
                            .font(.system(size: 9, weight: .medium, design: .rounded))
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
        .padding(10)
        .background(
            Color.white.opacity(0.16),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }
}
