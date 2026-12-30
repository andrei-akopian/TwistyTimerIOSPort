import Foundation
import Observation
import SwiftUI
import TwistyTimerCore

enum AppDestination: Equatable, Hashable {
    case timer
    case trainer(TrainerSubset)
    case algorithms(AlgSubset)
}

enum ActiveSheet: Identifiable {
    case puzzlePicker
    case categoryPicker
    case trainerPicker(TrainerSubset)
    case themePicker
    case colorScheme
    case exportImport
    case settings
    case about
    case addTime
    case scrambleHints
    case scrambleZoom
    case solveDetail(Solve)
    case algDetail(AlgorithmItem)

    var id: String {
        switch self {
        case .puzzlePicker: return "puzzlePicker"
        case .categoryPicker: return "categoryPicker"
        case .trainerPicker(let s): return "trainerPicker_\(s.rawValue)"
        case .themePicker: return "themePicker"
        case .colorScheme: return "colorScheme"
        case .exportImport: return "exportImport"
        case .settings: return "settings"
        case .about: return "about"
        case .addTime: return "addTime"
        case .scrambleHints: return "scrambleHints"
        case .scrambleZoom: return "scrambleZoom"
        case .solveDetail(let s): return "solveDetail_\(s.id)"
        case .algDetail(let a): return "algDetail_\(a.id)"
        }
    }
}

enum TimerPhase: Equatable {
    case idle
    case holding
    case ready
    case inspecting(secondsRemaining: Int, isPlusTwo: Bool)
    case running
}

@Observable
final class AppViewModel {
    let database: DatabaseManager
    let settings: AppSettings

    // Navigation
    var destination: AppDestination = .timer
    var isDrawerOpen: Bool = false
    var activeTab: Int = 0 // 0 = timer, 1 = list, 2 = graph
    var activeSheet: ActiveSheet?

    // Active puzzle/category context
    var currentPuzzle: PuzzleType = .threeByThree
    var currentTrainerSubset: TrainerSubset = .oll
    var currentCategory: String = "Normal"
    var showHistory: Bool = false

    // Timer state
    var timerPhase: TimerPhase = .idle
    var lastSolve: Solve?
    var displayedTimeMillis: Int64 = 0
    var displayedPenalty: Penalty = .none
    var hasStoppedTimerOnce: Bool = false
    var showUndoPenalty: Bool = false
    var showQuickActions: Bool = false
    var pbMessage: String?
    var isPersonalBestCelebration: Bool = false
    var isPersonalWorstAlert: Bool = false
    var showAverageRecordBadge: Bool = false

    // Scramble state
    var currentScramble: String = ""
    var isGeneratingScramble: Bool = false
    var scrambleVisualState: PuzzleVisualState?
    var crossHintText: String?
    var isComputingHint: Bool = false
    var canShowHint: Bool = false
    var trainerNeedsSelection: Bool = false

    // Data collections
    var solves: [Solve] = []
    var statistics: Statistics = Statistics.newAllTimeStatistics()
    var chartData: ChartData = .empty
    var algorithms: [AlgorithmItem] = []

    // List filters & selection
    var searchComment: String = ""
    var sortKey: SolveSortKey = .date
    var sortAscending: Bool = false
    var selectedSolveIDs: Set<Int64> = []
    var isSelectionMode: Bool = false

    // Export/Import feedback
    var toastMessage: String?

    private var scrambleTask: Task<Void, Never>?
    private var hintTask: Task<Void, Never>?

    var activePuzzleKey: String {
        switch destination {
        case .trainer(let subset): return subset.rawValue
        default: return currentPuzzle.rawValue
        }
    }

    var isTrainerMode: Bool {
        if case .trainer = destination { return true }
        return false
    }

    var isTimerActiveOrInspecting: Bool {
        switch timerPhase {
        case .running, .inspecting: return true
        default: return false
        }
    }

    var headerTitle: String {
        switch destination {
        case .timer:
            return currentPuzzle.displayName
        case .trainer(let subset):
            return subset.displayName
        case .algorithms:
            return "Algorithms"
        }
    }

    var headerSubtitle: String {
        switch destination {
        case .algorithms(let subset):
            return subset.rawValue
        default:
            return currentCategory.lowercased()
        }
    }

    init(database: DatabaseManager, settings: AppSettings) {
        self.database = database
        self.settings = settings
        let initialPuzzle = PuzzleType(rawValue: settings.lastUsedPuzzle) ?? .threeByThree
        self.currentPuzzle = initialPuzzle
        self.currentCategory = Self.resolveCategory(database: database, settings: settings, puzzleKey: initialPuzzle.rawValue)

        // Pre-warm Kociemba lookup tables asynchronously so first 3x3 scramble is instant
        Task.detached(priority: .utility) {
            KociembaSolver.warmUp()
        }

        reloadAllData()
        generateNewScramble()
    }

    private static func resolveCategory(database: DatabaseManager, settings: AppSettings, puzzleKey: String) -> String {
        let subtypes = database.getAllSubtypes(for: puzzleKey)
        if subtypes.isEmpty {
            settings.setLastCategory("Normal", for: puzzleKey)
            return "Normal"
        }
        let saved = settings.lastCategory(for: puzzleKey)
        if subtypes.contains(saved) {
            return saved
        }
        return subtypes[0]
    }

    // MARK: - Navigation

    func navigate(to newDestination: AppDestination) {
        isDrawerOpen = false
        guard newDestination != destination else { return }
        destination = newDestination
        isSelectionMode = false
        selectedSolveIDs.removeAll()
        showHistory = false

        switch newDestination {
        case .timer:
            currentPuzzle = PuzzleType(rawValue: settings.lastUsedPuzzle) ?? .threeByThree
            currentCategory = Self.resolveCategory(database: database, settings: settings, puzzleKey: currentPuzzle.rawValue)
            activeTab = 0
            resetTimerDisplay()
            reloadAllData()
            generateNewScramble()
        case .trainer(let subset):
            currentTrainerSubset = subset
            currentCategory = Self.resolveCategory(database: database, settings: settings, puzzleKey: subset.rawValue)
            activeTab = 0
            resetTimerDisplay()
            reloadAllData()
            generateNewScramble()
        case .algorithms(let subset):
            reloadAlgorithms(subset: subset)
        }
    }

    func selectPuzzle(_ puzzle: PuzzleType) {
        currentPuzzle = puzzle
        settings.lastUsedPuzzle = puzzle.rawValue
        currentCategory = Self.resolveCategory(database: database, settings: settings, puzzleKey: puzzle.rawValue)
        showHistory = false
        isSelectionMode = false
        selectedSolveIDs.removeAll()
        resetTimerDisplay()
        reloadAllData()
        generateNewScramble()
    }

    func selectCategory(_ category: String) {
        currentCategory = category
        settings.setLastCategory(category, for: activePuzzleKey)
        showHistory = false
        isSelectionMode = false
        selectedSolveIDs.removeAll()
        resetTimerDisplay()
        reloadAllData()
        if isTrainerMode {
            generateNewScramble()
        }
    }

    func toggleHistory() {
        showHistory.toggle()
        isSelectionMode = false
        selectedSolveIDs.removeAll()
        reloadSolves()
        reloadChart()
    }

    // MARK: - Data Reload

    func reloadAllData() {
        reloadSolves()
        reloadStatistics()
        reloadChart()
    }

    func reloadSolves() {
        solves = database.fetchSolves(
            puzzle: activePuzzleKey,
            subtype: currentCategory,
            history: showHistory,
            searchComment: searchComment,
            sortBy: sortKey,
            sortAscending: sortAscending
        )
    }

    func reloadStatistics() {
        statistics = database.computeStatistics(
            puzzle: activePuzzleKey,
            subtype: currentCategory,
            trimPercent: settings.statTrimSizePercent
        )
        evaluateAverageRecordBadge()
    }

    func reloadChart() {
        chartData = database.computeChartData(
            puzzle: activePuzzleKey,
            subtype: currentCategory,
            sessionOnly: !showHistory,
            trimPercent: settings.statTrimSizePercent
        )
    }

    func reloadAlgorithms(subset: AlgSubset) {
        algorithms = database.fetchAlgorithms(subset: subset)
    }

    // MARK: - Scramble & Hints

    func generateNewScramble() {
        scrambleTask?.cancel()
        hintTask?.cancel()
        crossHintText = nil
        canShowHint = false

        if isTrainerMode {
            let subset = currentTrainerSubset
            let selected = settings.trainerSelectedCases(subset: subset, category: currentCategory)
            if selected.isEmpty {
                trainerNeedsSelection = true
                currentScramble = "Tap \"\(subset.displayName)\" above to select cases to practice."
                scrambleVisualState = nil
                isGeneratingScramble = false
                return
            }
            trainerNeedsSelection = false
            isGeneratingScramble = true
            scrambleTask = Task.detached(priority: .userInitiated) { [weak self] in
                let scr = TrainerScrambler.generateScramble(subset: subset, selectedCases: selected) ?? ""
                let visual = PuzzleVisualState.simulate(puzzle: .threeByThree, scramble: scr)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    guard let self else { return }
                    self.currentScramble = scr
                    self.scrambleVisualState = visual
                    self.isGeneratingScramble = false
                }
            }
            return
        }

        trainerNeedsSelection = false
        guard settings.scrambleEnabled else {
            currentScramble = ""
            scrambleVisualState = nil
            isGeneratingScramble = false
            return
        }

        let puzzle = currentPuzzle
        let showHints = settings.showScrambleHints && puzzle == .threeByThree
        isGeneratingScramble = true

        scrambleTask = Task.detached(priority: .userInitiated) { [weak self] in
            let scr = ScrambleEngine.generateScramble(for: puzzle)
            let visual = PuzzleVisualState.simulate(puzzle: puzzle, scramble: scr)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self else { return }
                self.currentScramble = scr
                self.scrambleVisualState = visual
                self.isGeneratingScramble = false
                self.canShowHint = showHints
            }
        }
    }

    func setCustomScramble(_ custom: String) {
        scrambleTask?.cancel()
        hintTask?.cancel()
        let trimmed = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        currentScramble = trimmed
        scrambleVisualState = trimmed.isEmpty ? nil : PuzzleVisualState.simulate(puzzle: isTrainerMode ? .threeByThree : currentPuzzle, scramble: trimmed)
        crossHintText = nil
        canShowHint = false
        showQuickActions = false
        showUndoPenalty = false
    }

    func computeHintsIfNeeded() {
        guard canShowHint, !currentScramble.isEmpty else { return }
        hintTask?.cancel()
        let scramble = currentScramble
        let faces = settings.crossHintFaces
        let includeXCross = settings.showScrambleXCrossHints
        isComputingHint = true
        crossHintText = nil

        hintTask = Task.detached(priority: .userInitiated) { [weak self] in
            let activeFaces = faces.isEmpty ? Set<CubeFace>([.top]) : faces
            var parts = [CrossSolver.optimalCrossTip(scramble: scramble, enabledFaces: activeFaces)]
            if includeXCross {
                parts.append(XCrossSolver.optimalXCrossTip(scramble: scramble, enabledFaces: activeFaces))
            }
            let text = parts.filter { !$0.isEmpty }.joined(separator: "\n\n")
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self else { return }
                self.crossHintText = text
                self.isComputingHint = false
            }
        }
    }

    // MARK: - Recording & Mutating Solves

    func resetTimerDisplay() {
        displayedTimeMillis = 0
        displayedPenalty = .none
        lastSolve = nil
        showQuickActions = false
        showUndoPenalty = false
        pbMessage = nil
        isPersonalBestCelebration = false
        isPersonalWorstAlert = false
    }

    func recordSolve(elapsedMillis: Int, penalty: Penalty, scramble: String) {
        let finalTime = penalty == .plusTwo ? elapsedMillis + 2000 : elapsedMillis
        var solve = Solve(
            time: penalty == .dnf ? 0 : finalTime,
            puzzle: activePuzzleKey,
            subtype: currentCategory,
            date: Int64(Date().timeIntervalSince1970 * 1000.0),
            scramble: scramble,
            penalty: penalty,
            comment: "",
            isHistory: false
        )

        // Check PB/PW against pre-solve statistics
        evaluateRecordAlerts(for: solve)

        let id = database.addSolve(solve)
        solve.id = id
        lastSolve = solve
        displayedTimeMillis = Int64(solve.time)
        displayedPenalty = solve.penalty
        hasStoppedTimerOnce = true
        showQuickActions = settings.showQuickActions
        showUndoPenalty = false

        reloadAllData()
    }

    func addManualSolve(timeMillis: Int, penalty: Penalty, comment: String, useCurrentScramble: Bool) {
        let finalTime = penalty == .plusTwo ? timeMillis + 2000 : timeMillis
        var solve = Solve(
            time: penalty == .dnf ? 0 : finalTime,
            puzzle: activePuzzleKey,
            subtype: currentCategory,
            date: Int64(Date().timeIntervalSince1970 * 1000.0),
            scramble: useCurrentScramble ? currentScramble : "",
            penalty: penalty,
            comment: comment,
            isHistory: false
        )
        evaluateRecordAlerts(for: solve)
        let id = database.addSolve(solve)
        solve.id = id
        lastSolve = solve
        displayedTimeMillis = Int64(solve.time)
        displayedPenalty = solve.penalty
        hasStoppedTimerOnce = true
        showQuickActions = false
        showUndoPenalty = false
        reloadAllData()
        generateNewScramble()
    }

    func applyQuickPenalty(_ penalty: Penalty) {
        guard var solve = lastSolve else { return }
        solve = solve.applyingPenalty(penalty)
        database.updateSolve(solve)
        lastSolve = solve
        displayedTimeMillis = Int64(solve.time)
        displayedPenalty = solve.penalty
        showQuickActions = (penalty == .none) ? settings.showQuickActions : false
        showUndoPenalty = (penalty != .none)
        reloadAllData()
    }

    func updateLastSolveComment(_ comment: String) {
        guard var solve = lastSolve else { return }
        solve.comment = comment
        database.updateSolve(solve)
        lastSolve = solve
        reloadSolves()
        showToast("Comment saved")
    }

    func deleteLastSolve() {
        guard let solve = lastSolve else { return }
        database.deleteSolve(id: solve.id)
        resetTimerDisplay()
        reloadAllData()
    }

    func updateSolve(_ solve: Solve) {
        database.updateSolve(solve)
        if lastSolve?.id == solve.id {
            lastSolve = solve
            displayedTimeMillis = Int64(solve.time)
            displayedPenalty = solve.penalty
        }
        reloadAllData()
    }

    func deleteSolve(id: Int64) {
        database.deleteSolve(id: id)
        if lastSolve?.id == id {
            resetTimerDisplay()
        }
        reloadAllData()
    }

    func deleteSelectedSolves() {
        let ids = Array(selectedSolveIDs)
        guard !ids.isEmpty else { return }
        database.deleteSolves(ids: ids)
        if let lastId = lastSolve?.id, selectedSolveIDs.contains(lastId) {
            resetTimerDisplay()
        }
        selectedSolveIDs.removeAll()
        isSelectionMode = false
        reloadAllData()
    }

    func archiveCurrentSession() {
        database.moveAllSolvesToHistory(puzzle: activePuzzleKey, subtype: currentCategory)
        resetTimerDisplay()
        reloadAllData()
        showToast("Session moved to history")
    }

    func unarchiveSolves(count: Int) {
        let updated = database.unarchiveSolves(puzzle: activePuzzleKey, subtype: currentCategory, count: count)
        reloadAllData()
        showToast("Restored \(updated) solves")
    }

    func clearCurrentSession() {
        database.deleteAllFromSession(puzzle: activePuzzleKey, subtype: currentCategory)
        resetTimerDisplay()
        reloadAllData()
    }

    func countArchivedSolves() -> Int {
        database.countArchivedSolves(puzzle: activePuzzleKey, subtype: currentCategory)
    }

    // MARK: - Algorithms

    func updateAlgorithmAlgs(_ item: AlgorithmItem, newAlgs: String) {
        database.updateAlgorithmAlgs(id: item.id, algs: newAlgs)
        reloadAlgorithms(subset: item.subset)
    }

    func updateAlgorithmProgress(_ item: AlgorithmItem, progress: Int) {
        database.updateAlgorithmProgress(id: item.id, progress: progress)
        reloadAlgorithms(subset: item.subset)
    }

    func revertAlgorithmToDefault(_ item: AlgorithmItem) {
        let defaults = DefaultAlgorithms.defaultAlgs(subset: item.subset, name: item.name)
        database.updateAlgorithmAlgs(id: item.id, algs: defaults)
        reloadAlgorithms(subset: item.subset)
    }

    // MARK: - Records & Toasts

    private func evaluateRecordAlerts(for solve: Solve) {
        pbMessage = nil
        isPersonalBestCelebration = false
        isPersonalWorstAlert = false

        let validCount = statistics.allTimeNumSolves - statistics.allTimeNumDNFSolves
        guard solve.penalty != .dnf, solve.time > 0, validCount >= 4 else { return }

        let newTime = Int64(solve.time)
        let prevBest = statistics.allTimeBestTime
        let prevWorst = statistics.allTimeWorstTime

        if settings.showBestTimeAlert && prevBest > 0 && newTime < prevBest {
            let diff = TimeFormatter.convertTimeToString(prevBest - newTime)
            pbMessage = "New PB! -\(diff)"
            isPersonalBestCelebration = true
        } else if settings.showWorstTimeAlert && prevWorst > 0 && newTime > prevWorst {
            let diff = TimeFormatter.convertTimeToString(newTime - prevWorst)
            pbMessage = "Personal worst +\(diff)"
            isPersonalWorstAlert = true
        }
    }

    private func evaluateAverageRecordBadge() {
        guard settings.showSessionStats, settings.showAverageRecordEnabled, hasStoppedTimerOnce else {
            showAverageRecordBadge = false
            return
        }
        var found = false
        for n in [5, 12, 50, 100] {
            let current = AverageCalculator.translate(statistics.averageOf(n, isForCurrentSessionOnly: true)?.currentAverage ?? AverageCalculator.unknown)
            let best = AverageCalculator.translate(statistics.averageOf(n, isForCurrentSessionOnly: false)?.bestAverage ?? AverageCalculator.unknown)
            if current > 0 && best > 0 && current <= best {
                found = true
                break
            }
        }
        showAverageRecordBadge = found
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            if self?.toastMessage == message {
                self?.toastMessage = nil
            }
        }
    }
}
