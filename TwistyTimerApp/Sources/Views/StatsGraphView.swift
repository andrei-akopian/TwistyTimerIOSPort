import Charts
import SwiftUI
import TwistyTimerCore

struct StatsGraphView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var selectedStatsTab = 0 // 0 = Improvement, 1 = Averages, 2 = Other

    var body: some View {
        let theme = settings.activeTheme
        let chartData = viewModel.chartData

        ScrollView {
            VStack(spacing: 14) {
                // Chart Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(viewModel.showHistory ? "All-Time Progress" : "Session Progress")
                            .font(.quicksand(14, bold: true))
                            .foregroundStyle(theme.chartTextColor)
                        Spacer()
                        if chartData.meanTimeMillis > 0 {
                            Text("Mean: \(TimeFormatter.convertTimeToString(chartData.meanTimeMillis))")
                                .font(.quicksand(12))
                                .foregroundStyle(theme.chartTextColor.opacity(0.85))
                        }
                    }

                    if chartData.allTimes.isEmpty {
                        Text("Complete a solve to see your progress graph.")
                            .font(.quicksand(13))
                            .foregroundStyle(theme.chartTextColor.opacity(0.75))
                            .frame(maxWidth: .infinity, minHeight: 200)
                    } else {
                        Chart {
                            // All solves
                            ForEach(chartData.allTimes) { pt in
                                LineMark(
                                    x: .value("Solve", pt.x),
                                    y: .value("Time", pt.y),
                                    series: .value("Series", "Times")
                                )
                                .foregroundStyle(theme.chartAllTimesColor)
                                .lineStyle(StrokeStyle(lineWidth: chartData.isSessionOnly ? 1.8 : 1.0))
                            }

                            // Best time progression
                            ForEach(chartData.bestTimes) { pt in
                                LineMark(
                                    x: .value("Solve", pt.x),
                                    y: .value("Time", pt.y),
                                    series: .value("Series", "Best")
                                )
                                .foregroundStyle(theme.chartBestTimesColor)
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

                                PointMark(
                                    x: .value("Solve", pt.x),
                                    y: .value("Time", pt.y)
                                )
                                .foregroundStyle(theme.chartBestTimesColor)
                                .symbolSize(24)
                            }

                            // Average-of-N series
                            ForEach(Array(chartData.averages.enumerated()), id: \.element.id) { idx, series in
                                let lineColor = idx == 0 ? theme.chartExtra1Color : theme.chartExtra2Color
                                ForEach(series.points) { pt in
                                    LineMark(
                                        x: .value("Solve", pt.x),
                                        y: .value("Time", pt.y),
                                        series: .value("Series", series.label)
                                    )
                                    .foregroundStyle(lineColor)
                                    .lineStyle(StrokeStyle(lineWidth: chartData.isSessionOnly ? 1.6 : 1.1))
                                }
                                if let bestPt = series.bestPoint {
                                    PointMark(
                                        x: .value("Solve", bestPt.x),
                                        y: .value("Time", bestPt.y)
                                    )
                                    .foregroundStyle(lineColor)
                                    .symbolSize(34)
                                }
                            }
                        }
                        .chartYAxis {
                            AxisMarks(position: .trailing) { val in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [4, 4]))
                                    .foregroundStyle(theme.chartGridColor.opacity(0.6))
                                AxisValueLabel {
                                    if let sec = val.as(Double.self) {
                                        Text(TimeFormatter.convertTimeToString(Int64(sec * 1000), format: .noMilli))
                                            .font(.quicksand(10))
                                            .foregroundStyle(theme.chartAxisColor)
                                    }
                                }
                            }
                        }
                        .chartXAxis {
                            AxisMarks { val in
                                AxisValueLabel {
                                    if let x = val.as(Int.self) {
                                        Text("\(x + 1)")
                                            .font(.quicksand(10))
                                            .foregroundStyle(theme.chartTextColor)
                                    }
                                }
                            }
                        }
                        .frame(height: 220)

                        // Custom Legend
                        HStack(spacing: 12) {
                            legendDot(color: theme.chartAllTimesColor, label: "Times", textColor: theme.chartTextColor)
                            legendDot(color: theme.chartBestTimesColor, label: "Best", textColor: theme.chartTextColor)
                            ForEach(Array(chartData.averages.enumerated()), id: \.element.id) { idx, series in
                                legendDot(
                                    color: idx == 0 ? theme.chartExtra1Color : theme.chartExtra2Color,
                                    label: series.label,
                                    textColor: theme.chartTextColor
                                )
                            }
                        }
                        .padding(.top, 2)
                    }
                }
                .padding(14)

                // 3-Tab Statistics Card
                VStack(spacing: 10) {
                    HStack(spacing: 6) {
                        statTabButton(index: 0, title: "Improvement", theme: theme)
                        statTabButton(index: 1, title: "Averages", theme: theme)
                        statTabButton(index: 2, title: "Other", theme: theme)
                    }

                    Group {
                        switch selectedStatsTab {
                        case 0: improvementTable(theme: theme)
                        case 1: averagesTable(theme: theme)
                        default: otherTable(theme: theme)
                        }
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(theme.cardBgColor)
                            .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
                    )
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 16)
            }
        }
    }

    private func legendDot(color: Color, label: String, textColor: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.quicksand(11)).foregroundStyle(textColor)
        }
    }

    private func statTabButton(index: Int, title: String, theme: AppTheme) -> some View {
        let active = selectedStatsTab == index
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedStatsTab = index
            }
        } label: {
            Text(title)
                .font(.quicksand(13, bold: true))
                .foregroundStyle(active ? theme.cardTextColor : theme.cardTextFadedColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(active ? theme.cardBgColor : theme.cardBgFadedColor.opacity(0.85))
                )
        }
        .buttonStyle(.plain)
    }

    private func improvementTable(theme: AppTheme) -> some View {
        let s = viewModel.statistics
        let rows: [(String, String, String)] = [
            ("Deviation", fmt(s.allTimeStdDeviation), fmt(s.sessionStdDeviation)),
            ("Ao12", fmt(s.averageOf(12, isForCurrentSessionOnly: false)?.bestAverage), fmt(s.averageOf(12, isForCurrentSessionOnly: true)?.bestAverage)),
            ("Ao50", fmt(s.averageOf(50, isForCurrentSessionOnly: false)?.bestAverage), fmt(s.averageOf(50, isForCurrentSessionOnly: true)?.bestAverage)),
            ("Ao100", fmt(s.averageOf(100, isForCurrentSessionOnly: false)?.bestAverage), fmt(s.averageOf(100, isForCurrentSessionOnly: true)?.bestAverage)),
            ("Best", fmt(s.allTimeBestTime), fmt(s.sessionBestTime)),
            ("Count", "\(s.allTimeNumSolves)", "\(s.sessionNumSolves)"),
        ]
        return twoColumnGrid(headers: ("", "All-Time", "Session"), rows: rows, theme: theme)
    }

    private func averagesTable(theme: AppTheme) -> some View {
        let s = viewModel.statistics
        let ns = [3, 5, 12, 50, 100, 1000]
        return VStack(spacing: 0) {
            HStack {
                Text("N").frame(width: 44, alignment: .leading)
                Text("Best").frame(maxWidth: .infinity, alignment: .trailing)
                Text("Session").frame(maxWidth: .infinity, alignment: .trailing)
                Text("Current").frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.quicksand(12, bold: true))
            .foregroundStyle(theme.cardTextFadedColor)
            .padding(.bottom, 6)

            Divider().background(theme.cardDividerColor)

            ForEach(Array(ns.enumerated()), id: \.offset) { idx, n in
                let bestAll = fmt(s.averageOf(n, isForCurrentSessionOnly: false)?.bestAverage)
                let bestSess = fmt(s.averageOf(n, isForCurrentSessionOnly: true)?.bestAverage)
                let current = fmt(s.averageOf(n, isForCurrentSessionOnly: true)?.currentAverage)
                HStack {
                    Text("\(n)").font(.quicksand(13, bold: true)).frame(width: 44, alignment: .leading)
                    Text(bestAll).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                    Text(bestSess).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                    Text(current).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.quicksand(13))
                .foregroundStyle(theme.cardTextColor)
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
                .background(idx % 2 == 1 ? theme.cardBgAltColor : .clear)
            }
        }
    }

    private func otherTable(theme: AppTheme) -> some View {
        let s = viewModel.statistics
        let rows: [(String, String, String)] = [
            ("Best", fmt(s.allTimeBestTime), fmt(s.sessionBestTime)),
            ("Worst", fmt(s.allTimeWorstTime), fmt(s.sessionWorstTime)),
            ("Deviation", fmt(s.allTimeStdDeviation), fmt(s.sessionStdDeviation)),
            ("Mean", fmt(s.allTimeMeanTime), fmt(s.sessionMeanTime)),
            ("Total", fmt(s.allTimeTotalTime, format: .large), fmt(s.sessionTotalTime, format: .large)),
            ("Count", "\(s.allTimeNumSolves)", "\(s.sessionNumSolves)"),
        ]
        return twoColumnGrid(headers: ("", "All-Time", "Session"), rows: rows, theme: theme)
    }

    private func twoColumnGrid(headers: (String, String, String), rows: [(String, String, String)], theme: AppTheme) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(headers.0).frame(maxWidth: .infinity, alignment: .leading)
                Text(headers.1).frame(maxWidth: .infinity, alignment: .trailing)
                Text(headers.2).frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.quicksand(12, bold: true))
            .foregroundStyle(theme.cardTextFadedColor)
            .padding(.bottom, 6)

            Divider().background(theme.cardDividerColor)

            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                HStack {
                    Text(row.0).font(.quicksand(13, bold: true)).frame(maxWidth: .infinity, alignment: .leading)
                    Text(row.1).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                    Text(row.2).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.quicksand(13))
                .foregroundStyle(theme.cardTextColor)
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
                .background(idx % 2 == 1 ? theme.cardBgAltColor : .clear)
            }
        }
    }

    private func fmt(_ raw: Int64?, format: TimeFormatStyle = .default) -> String {
        guard let raw else { return "--" }
        return TimeFormatter.convertTimeToString(AverageCalculator.translate(raw), format: format)
    }
}
