import Charts
import SwiftUI
import TwistyTimerCore

struct StatsGraphView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var selectedStatsTab = 0 // 0 = Averages, 1 = Improvement, 2 = Summary
    @State private var selectedSolveIndex: Int?

    var body: some View {
        let s = viewModel.statistics
        let chartData = viewModel.chartData

        ScrollView {
            VStack(spacing: 16) {
                Picker("Scope", selection: Binding(
                    get: { viewModel.showHistory },
                    set: { viewModel.setShowHistory($0) }
                )) {
                    Text("Session").tag(false)
                    Text("All-Time").tag(true)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                // Hero KPI Grid
                let isAllTime = viewModel.showHistory
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    kpiCard(title: "Best", value: fmt(isAllTime ? s.allTimeBestTime : s.sessionBestTime), accent: .green)
                    kpiCard(
                        title: isAllTime ? "Best Ao5" : "Current Ao5",
                        value: fmt(isAllTime ? s.averageOf(5, isForCurrentSessionOnly: false)?.bestAverage : s.averageOf(5, isForCurrentSessionOnly: true)?.currentAverage),
                        accent: .blue
                    )
                    kpiCard(
                        title: isAllTime ? "Best Ao12" : "Current Ao12",
                        value: fmt(isAllTime ? s.averageOf(12, isForCurrentSessionOnly: false)?.bestAverage : s.averageOf(12, isForCurrentSessionOnly: true)?.currentAverage),
                        accent: .purple
                    )
                    kpiCard(
                        title: "Mean (\(isAllTime ? s.allTimeNumSolves : s.sessionNumSolves))",
                        value: fmt(isAllTime ? s.allTimeMeanTime : s.sessionMeanTime),
                        accent: .orange
                    )
                }
                .padding(.horizontal, 16)

                // Interactive Swift Chart Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(isAllTime ? "All-Time Trend" : "Session Trend")
                            .font(.headline)
                        Spacer()
                        if let selected = selectedSolveIndex,
                           let pt = chartData.allTimes.first(where: { $0.x == selected }) {
                            Text("#\(pt.x + 1): \(TimeFormatter.convertTimeToString(Int64(pt.y * 1000)))")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(Color.accentColor)
                        } else if chartData.meanTimeMillis > 0 {
                            Text("Mean \(TimeFormatter.convertTimeToString(chartData.meanTimeMillis))")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    if chartData.allTimes.isEmpty {
                        ContentUnavailableView(
                            "No Chart Data",
                            systemImage: "chart.xyaxis.line",
                            description: Text("Complete a solve to visualize your progress.")
                        )
                        .frame(height: 200)
                    } else {
                        Chart {
                            ForEach(chartData.allTimes) { pt in
                                LineMark(
                                    x: .value("Solve", pt.x),
                                    y: .value("Time", pt.y),
                                    series: .value("Series", "Times")
                                )
                                .foregroundStyle(Color.primary.opacity(0.65))
                                .lineStyle(StrokeStyle(lineWidth: chartData.isSessionOnly ? 1.8 : 1.0))
                            }

                            ForEach(chartData.bestTimes) { pt in
                                LineMark(
                                    x: .value("Solve", pt.x),
                                    y: .value("Time", pt.y),
                                    series: .value("Series", "Best")
                                )
                                .foregroundStyle(Color.orange)
                                .lineStyle(StrokeStyle(lineWidth: 1.6, dash: [4, 4]))

                                PointMark(
                                    x: .value("Solve", pt.x),
                                    y: .value("Time", pt.y)
                                )
                                .foregroundStyle(Color.orange)
                                .symbolSize(24)
                            }

                            ForEach(Array(chartData.averages.enumerated()), id: \.element.id) { idx, series in
                                let lineColor: Color = idx == 0 ? .red : .green
                                ForEach(series.points) { pt in
                                    LineMark(
                                        x: .value("Solve", pt.x),
                                        y: .value("Time", pt.y),
                                        series: .value("Series", series.label)
                                    )
                                    .foregroundStyle(lineColor)
                                    .lineStyle(StrokeStyle(lineWidth: chartData.isSessionOnly ? 1.8 : 1.2))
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

                            if let selectedSolveIndex,
                               let pt = chartData.allTimes.first(where: { $0.x == selectedSolveIndex }) {
                                RuleMark(x: .value("Selected", pt.x))
                                    .foregroundStyle(Color.accentColor.opacity(0.45))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                PointMark(x: .value("Selected", pt.x), y: .value("Time", pt.y))
                                    .foregroundStyle(Color.accentColor)
                                    .symbolSize(55)
                            }
                        }
                        .chartYScale(domain: .automatic(includesZero: false))
                        .chartXSelection(value: $selectedSolveIndex)
                        .chartYAxis {
                            AxisMarks(position: .trailing) { val in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                                    .foregroundStyle(Color(.separator))
                                AxisValueLabel {
                                    if let sec = val.as(Double.self) {
                                        Text(TimeFormatter.convertTimeToString(Int64(sec * 1000), format: .noMilli))
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .chartXAxis {
                            AxisMarks { val in
                                AxisValueLabel {
                                    if let x = val.as(Int.self) {
                                        Text("\(x + 1)")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .frame(height: 220)

                        HStack(spacing: 14) {
                            legendDot(color: Color.primary.opacity(0.7), label: "Times")
                            legendDot(color: .orange, label: "Best")
                            ForEach(Array(chartData.averages.enumerated()), id: \.element.id) { idx, series in
                                legendDot(color: idx == 0 ? .red : .green, label: series.label)
                            }
                        }
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                .padding(.horizontal, 16)

                // Tabbed Statistics Breakdown
                VStack(spacing: 12) {
                    Picker("Stats Table", selection: $selectedStatsTab) {
                        Text("Averages").tag(0)
                        Text("Improvement").tag(1)
                        Text("Summary").tag(2)
                    }
                    .pickerStyle(.segmented)

                    Group {
                        switch selectedStatsTab {
                        case 0: averagesTable()
                        case 1: improvementTable()
                        default: summaryTable()
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .padding(.top, 4)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Statistics")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    viewModel.activeSheet = .puzzlePicker
                } label: {
                    let label = viewModel.isTrainerMode ? viewModel.currentTrainerSubset.rawValue : viewModel.currentPuzzle.informalName
                    Text("\(label) · \(viewModel.currentCategory)")
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if let ao5 = s.formatAverageOfN(5, puzzleName: viewModel.headerTitle) {
                        ShareLink(item: ao5) { Label("Share Ao5", systemImage: "square.and.arrow.up") }
                    }
                    if let ao12 = s.formatAverageOfN(12, puzzleName: viewModel.headerTitle) {
                        ShareLink(item: ao12) { Label("Share Ao12", systemImage: "square.and.arrow.up") }
                    }
                    if s.sessionNumSolves > 0 {
                        ShareLink(item: s.createHistogram(puzzleName: viewModel.headerTitle)) {
                            Label("Share Histogram", systemImage: "chart.bar.xaxis")
                        }
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .disabled(s.sessionNumSolves == 0)
            }
        }
    }

    private func kpiCard(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(value == "--" ? Color.secondary : accent)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
    }

    private func averagesTable() -> some View {
        let s = viewModel.statistics
        let ns = [3, 5, 12, 50, 100, 1000]
        return VStack(spacing: 0) {
            HStack {
                Text("N").frame(width: 44, alignment: .leading)
                Text("Best").frame(maxWidth: .infinity, alignment: .trailing)
                Text("Session").frame(maxWidth: .infinity, alignment: .trailing)
                Text("Current").frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.bottom, 8)

            Divider()

            ForEach(Array(ns.enumerated()), id: \.offset) { idx, n in
                HStack {
                    Text("\(n)").font(.subheadline.weight(.semibold)).frame(width: 44, alignment: .leading)
                    Text(fmt(s.averageOf(n, isForCurrentSessionOnly: false)?.bestAverage)).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                    Text(fmt(s.averageOf(n, isForCurrentSessionOnly: true)?.bestAverage)).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                    Text(fmt(s.averageOf(n, isForCurrentSessionOnly: true)?.currentAverage)).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.subheadline)
                .padding(.vertical, 8)
                .padding(.horizontal, 4)
                .background(idx % 2 == 1 ? Color(.tertiarySystemGroupedBackground) : .clear)
            }
        }
    }

    private func improvementTable() -> some View {
        let s = viewModel.statistics
        let rows: [(String, String, String)] = [
            ("Deviation", fmt(s.allTimeStdDeviation), fmt(s.sessionStdDeviation)),
            ("Ao12", fmt(s.averageOf(12, isForCurrentSessionOnly: false)?.bestAverage), fmt(s.averageOf(12, isForCurrentSessionOnly: true)?.bestAverage)),
            ("Ao50", fmt(s.averageOf(50, isForCurrentSessionOnly: false)?.bestAverage), fmt(s.averageOf(50, isForCurrentSessionOnly: true)?.bestAverage)),
            ("Ao100", fmt(s.averageOf(100, isForCurrentSessionOnly: false)?.bestAverage), fmt(s.averageOf(100, isForCurrentSessionOnly: true)?.bestAverage)),
            ("Best", fmt(s.allTimeBestTime), fmt(s.sessionBestTime)),
            ("Count", "\(s.allTimeNumSolves)", "\(s.sessionNumSolves)"),
        ]
        return twoColumnGrid(rows: rows)
    }

    private func summaryTable() -> some View {
        let s = viewModel.statistics
        let rows: [(String, String, String)] = [
            ("Best", fmt(s.allTimeBestTime), fmt(s.sessionBestTime)),
            ("Worst", fmt(s.allTimeWorstTime), fmt(s.sessionWorstTime)),
            ("Deviation", fmt(s.allTimeStdDeviation), fmt(s.sessionStdDeviation)),
            ("Mean", fmt(s.allTimeMeanTime), fmt(s.sessionMeanTime)),
            ("Total", fmt(s.allTimeTotalTime, format: .large), fmt(s.sessionTotalTime, format: .large)),
            ("Count", "\(s.allTimeNumSolves)", "\(s.sessionNumSolves)"),
        ]
        return twoColumnGrid(rows: rows)
    }

    private func twoColumnGrid(rows: [(String, String, String)]) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("").frame(maxWidth: .infinity, alignment: .leading)
                Text("All-Time").frame(maxWidth: .infinity, alignment: .trailing)
                Text("Session").frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.bottom, 8)

            Divider()

            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                HStack {
                    Text(row.0).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
                    Text(row.1).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                    Text(row.2).monospacedDigit().frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.subheadline)
                .padding(.vertical, 8)
                .padding(.horizontal, 4)
                .background(idx % 2 == 1 ? Color(.tertiarySystemGroupedBackground) : .clear)
            }
        }
    }

    private func fmt(_ raw: Int64?, format: TimeFormatStyle = .default) -> String {
        guard let raw else { return "--" }
        return TimeFormatter.convertTimeToString(AverageCalculator.translate(raw), format: format)
    }
}
