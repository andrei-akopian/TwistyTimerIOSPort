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
    @State private var shareText: String?

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f
    }()

    var body: some View {
        let theme = settings.activeTheme

        VStack(spacing: 10) {
            // Search & Actions Bar
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(theme.cardTextFadedColor)
                    TextField("Search comments", text: $viewModel.searchComment)
                        .font(.quicksand(14))
                        .foregroundStyle(theme.cardTextColor)
                        .onChange(of: viewModel.searchComment) { _, _ in
                            viewModel.reloadSolves()
                        }
                    if !viewModel.searchComment.isEmpty {
                        Button {
                            viewModel.searchComment = ""
                            viewModel.reloadSolves()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(theme.cardTextFadedColor)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 12).fill(theme.cardBgColor))

                HStack(spacing: 8) {
                    actionChip(icon: "plus", title: "Add", theme: theme) {
                        viewModel.activeSheet = .addTime
                    }
                    if !viewModel.showHistory {
                        actionChip(icon: "archivebox", title: "Archive", theme: theme) {
                            showArchiveConfirm = true
                        }
                        if settings.showClearButton {
                            actionChip(icon: "trash", title: "Clear", theme: theme) {
                                showClearConfirm = true
                            }
                        }
                    }
                    Spacer()

                    Menu {
                        Button {
                            archivedCount = viewModel.countArchivedSolves()
                            unarchiveCountText = min(5, max(1, archivedCount)).description
                            showUnarchivePrompt = true
                        } label: {
                            Label("Restore from history", systemImage: "arrow.uturn.backward.circle")
                        }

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

                        Picker("Sort by", selection: $viewModel.sortKey) {
                            Text("Date").tag(SolveSortKey.date)
                            Text("Time").tag(SolveSortKey.time)
                        }
                        .onChange(of: viewModel.sortKey) { _, _ in viewModel.reloadSolves() }

                        Button {
                            viewModel.sortAscending.toggle()
                            viewModel.reloadSolves()
                        } label: {
                            Label(
                                viewModel.sortAscending ? "Ascending" : "Descending",
                                systemImage: viewModel.sortAscending ? "arrow.up" : "arrow.down"
                            )
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 20))
                            .foregroundStyle(theme.baseTimerTextColor)
                            .frame(width: 36, height: 34)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            // Solve Grid
            if viewModel.solves.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: viewModel.showHistory ? "clock.arrow.circlepath" : "cube.transparent")
                        .font(.system(size: 46))
                        .foregroundStyle(theme.baseTimerTextColor.opacity(0.6))
                    Text(viewModel.showHistory ? "No archived solves yet." : "No solves in this session yet.\nTime a solve to get started!")
                        .font(.quicksand(15))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(theme.baseTimerTextColor.opacity(0.8))
                }
                .padding()
                Spacer()
            } else {
                ScrollView {
                    let columns = [GridItem(.adaptive(minimum: 108, maximum: 150), spacing: 8)]
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(viewModel.solves) { solve in
                            solveCard(solve, theme: theme)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                }
            }
        }
        .alert("Archive Session?", isPresented: $showArchiveConfirm) {
            Button("Move to History") {
                viewModel.archiveCurrentSession()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All solves in this session will be moved to history so you can start a fresh session.")
        }
        .alert("Clear Session?", isPresented: $showClearConfirm) {
            Button("Delete All", role: .destructive) {
                viewModel.clearCurrentSession()
            }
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

    private func actionChip(icon: String, title: String, theme: AppTheme, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(.quicksand(12.5, bold: true))
            }
            .foregroundStyle(theme.cardTextColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(theme.cardBgColor.opacity(0.95)))
        }
        .buttonStyle(.plain)
    }

    private func solveCard(_ solve: Solve, theme: AppTheme) -> some View {
        let isSelected = viewModel.selectedSolveIDs.contains(solve.id)
        let timeLabel: String = {
            if solve.penalty == .dnf { return "DNF" }
            let base = TimeFormatter.convertTimeToString(solve.time)
            return solve.penalty == .plusTwo ? "\(base)+" : base
        }()
        let date = Date(timeIntervalSince1970: Double(solve.date) / 1000.0)

        return VStack(spacing: 4) {
            HStack {
                Text(dateFormatter.string(from: date))
                    .font(.quicksand(10))
                    .foregroundStyle(theme.cardTextFadedColor)
                Spacer()
                if !solve.comment.isEmpty {
                    Image(systemName: "text.bubble.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(theme.itemListActionColor)
                }
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.itemListActionColor)
                }
            }
            Text(timeLabel)
                .font(.quicksand(18, bold: true))
                .monospacedDigit()
                .foregroundStyle(solve.penalty == .dnf ? Color.red : theme.cardTextColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? theme.itemListSelectedBgColor : theme.cardBgColor)
                .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? theme.itemListActionColor : .clear, lineWidth: 2)
        )
        .onTapGesture {
            if viewModel.isSelectionMode {
                toggleSelection(solve.id)
            } else {
                viewModel.activeSheet = .solveDetail(solve)
            }
        }
        .onLongPressGesture {
            if !viewModel.isSelectionMode {
                viewModel.isSelectionMode = true
            }
            toggleSelection(solve.id)
        }
    }

    private func toggleSelection(_ id: Int64) {
        if viewModel.selectedSolveIDs.contains(id) {
            viewModel.selectedSolveIDs.remove(id)
            if viewModel.selectedSolveIDs.isEmpty {
                viewModel.isSelectionMode = false
            }
        } else {
            viewModel.selectedSolveIDs.insert(id)
        }
    }
}
