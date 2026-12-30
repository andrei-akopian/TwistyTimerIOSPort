import SwiftUI
import TwistyTimerCore

struct TimesListView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var showArchiveConfirm = false
    @State private var showClearConfirm = false
    @State private var showUnarchivePrompt = false
    @State private var unarchiveCountText = "5"
    @State private var archivedCount = 0

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f
    }()

    private var bestSessionSolveId: Int64? {
        viewModel.solves
            .filter { $0.penalty != .dnf && $0.time > 0 }
            .min(by: { $0.time < $1.time })?.id
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Scope", selection: Binding(
                get: { viewModel.showHistory },
                set: { viewModel.setShowHistory($0) }
            )) {
                Text("Session").tag(false)
                Text("History").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            if viewModel.solves.isEmpty {
                Spacer()
                ContentUnavailableView(
                    viewModel.showHistory ? "No Archived Solves" : "No Solves Yet",
                    systemImage: viewModel.showHistory ? "clock.arrow.circlepath" : "timer",
                    description: Text(
                        viewModel.searchComment.isEmpty
                        ? (viewModel.showHistory ? "Archive a session to view past solves here." : "Complete a solve on the Timer tab to start tracking.")
                        : "No solves match \"\(viewModel.searchComment)\"."
                    )
                )
                Spacer()
            } else {
                ScrollView {
                    let bestId = bestSessionSolveId
                    let columns = [GridItem(.adaptive(minimum: 104, maximum: 150), spacing: 10)]
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(viewModel.solves) { solve in
                            solveCard(solve, isBest: solve.id == bestId)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(viewModel.headerTitle)
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $viewModel.searchComment, prompt: "Search comments")
        .onChange(of: viewModel.searchComment) { _, _ in
            viewModel.reloadSolves()
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if viewModel.isSelectionMode {
                    Button("Cancel") {
                        viewModel.isSelectionMode = false
                        viewModel.selectedSolveIDs.removeAll()
                    }
                } else {
                    Button {
                        viewModel.activeSheet = .puzzlePicker
                    } label: {
                        Text(viewModel.currentCategory)
                            .font(.subheadline.weight(.medium))
                    }
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                if viewModel.isSelectionMode {
                    Button(role: .destructive) {
                        viewModel.deleteSelectedSolves()
                    } label: {
                        Label("Delete (\(viewModel.selectedSolveIDs.count))", systemImage: "trash")
                    }
                    .disabled(viewModel.selectedSolveIDs.isEmpty)
                } else {
                    HStack(spacing: 12) {
                        Button {
                            viewModel.activeSheet = .addTime
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Add Solve")

                        Menu {
                            Button {
                                viewModel.isSelectionMode = true
                            } label: {
                                Label("Select Solves", systemImage: "checkmark.circle")
                            }

                            if !viewModel.showHistory {
                                Button {
                                    showArchiveConfirm = true
                                } label: {
                                    Label("Archive Session", systemImage: "archivebox")
                                }
                            }

                            Button {
                                archivedCount = viewModel.countArchivedSolves()
                                unarchiveCountText = min(5, max(1, archivedCount)).description
                                showUnarchivePrompt = true
                            } label: {
                                Label("Restore from History", systemImage: "arrow.uturn.backward.circle")
                            }

                            if !viewModel.showHistory && settings.showClearButton {
                                Button(role: .destructive) {
                                    showClearConfirm = true
                                } label: {
                                    Label("Clear Session", systemImage: "trash")
                                }
                            }

                            Divider()

                            if let ao5 = viewModel.statistics.formatAverageOfN(5, puzzleName: viewModel.headerTitle) {
                                ShareLink(item: ao5) {
                                    Label("Share Ao5", systemImage: "square.and.arrow.up")
                                }
                            }
                            if let ao12 = viewModel.statistics.formatAverageOfN(12, puzzleName: viewModel.headerTitle) {
                                ShareLink(item: ao12) {
                                    Label("Share Ao12", systemImage: "square.and.arrow.up")
                                }
                            }
                            if viewModel.statistics.sessionNumSolves > 0 {
                                ShareLink(item: viewModel.statistics.createHistogram(puzzleName: viewModel.headerTitle)) {
                                    Label("Share Histogram", systemImage: "chart.bar.xaxis")
                                }
                            }

                            Divider()

                            Picker("Sort By", selection: $viewModel.sortKey) {
                                Text("Date").tag(SolveSortKey.date)
                                Text("Time").tag(SolveSortKey.time)
                            }
                            .onChange(of: viewModel.sortKey) { _, _ in viewModel.reloadSolves() }

                            Button {
                                viewModel.sortAscending.toggle()
                                viewModel.reloadSolves()
                            } label: {
                                Label(
                                    viewModel.sortAscending ? "Order: Ascending" : "Order: Descending",
                                    systemImage: viewModel.sortAscending ? "arrow.up" : "arrow.down"
                                )
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .accessibilityLabel("More Options")
                    }
                }
            }
        }
        .alert("Archive Session?", isPresented: $showArchiveConfirm) {
            Button("Move to History") { viewModel.archiveCurrentSession() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All solves in this session will be moved to history so you can start a fresh session.")
        }
        .alert("Clear Session?", isPresented: $showClearConfirm) {
            Button("Delete All", role: .destructive) { viewModel.clearCurrentSession() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete all solves in the current session.")
        }
        .alert("Restore from History", isPresented: $showUnarchivePrompt) {
            TextField("Number of solves", text: $unarchiveCountText)
                .keyboardType(.numberPad)
            Button("Restore") {
                if let count = Int(unarchiveCountText), count > 0 {
                    viewModel.unarchiveSolves(count: count)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\(archivedCount) archived solves available. How many recent solves would you like to restore?")
        }
    }

    private func solveCard(_ solve: Solve, isBest: Bool) -> some View {
        let isSelected = viewModel.selectedSolveIDs.contains(solve.id)
        let timeLabel: String = {
            if solve.penalty == .dnf { return "DNF" }
            let base = TimeFormatter.convertTimeToString(solve.time)
            return solve.penalty == .plusTwo ? "\(base)+" : base
        }()
        let timeColor: Color = {
            switch solve.penalty {
            case .dnf: return .red
            case .plusTwo: return .orange
            default: return isBest ? .green : .primary
            }
        }()
        let date = Date(timeIntervalSince1970: Double(solve.date) / 1000.0)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(dateFormatter.string(from: date))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                if isBest {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.yellow)
                }
                if !solve.comment.isEmpty {
                    Image(systemName: "text.bubble.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.accentColor)
                }
            }

            Text(timeLabel)
                .font(.system(size: 19, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(timeColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.14) : Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture {
            if viewModel.isSelectionMode {
                toggleSelection(solve.id)
            } else {
                viewModel.activeSheet = .solveDetail(solve)
            }
        }
        .contextMenu {
            Button { viewModel.updateSolve(solve.applyingPenalty(.none)) } label: {
                Label("OK (No Penalty)", systemImage: "checkmark")
            }
            Button { viewModel.updateSolve(solve.applyingPenalty(.plusTwo)) } label: {
                Label("+2 Penalty", systemImage: "plus.circle")
            }
            Button { viewModel.updateSolve(solve.applyingPenalty(.dnf)) } label: {
                Label("DNF", systemImage: "xmark.circle")
            }
            Divider()
            Button {
                var updated = solve
                updated.isHistory.toggle()
                viewModel.updateSolve(updated)
            } label: {
                Label(
                    solve.isHistory ? "Move to Session" : "Move to History",
                    systemImage: solve.isHistory ? "arrow.uturn.backward.circle" : "archivebox"
                )
            }
            Button(role: .destructive) {
                viewModel.deleteSolve(id: solve.id)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func toggleSelection(_ id: Int64) {
        if viewModel.selectedSolveIDs.contains(id) {
            viewModel.selectedSolveIDs.remove(id)
        } else {
            viewModel.selectedSolveIDs.insert(id)
        }
    }
}
