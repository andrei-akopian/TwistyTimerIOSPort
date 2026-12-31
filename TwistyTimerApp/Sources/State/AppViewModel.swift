import Foundation
import Observation
import SwiftUI
import TwistyTimerCore
import UIKit

enum MainTab: Int, Hashable, CaseIterable {
    case timer
    case solves
    case stats
    case algorithms
    case settings
}

enum ActiveSheet: Identifiable {
    case puzzlePicker
    case categoryPicker
    case trainerPicker(TrainerSubset)
    case themePicker
    case colorScheme
    case exportImport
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
        case .addTime: return "addTime"
        case .scrambleHints: return "scrambleHints"
        case .scrambleZoom: return "scrambleZoom"
        case .solveDetail(let s): return "solveDetail_\(s.id)"
        case .algDetail(let a): return "algDetail_\(a.id)"
        }
    }
}

@Observable
final class AppViewModel {
    let database: DatabaseManager
    let settings: AppSettings
    private let puzzleScrambleGenerator: any PuzzleScrambleGenerating
    private let trainerScrambleGenerator: any TrainerScrambleGenerating

    // Navigation
    var selectedMainTab: MainTab = .timer
    var activeSheet: ActiveSheet?
    var activeAlgSubset: AlgSubset = .oll

    // Active puzzle/trainer/category context
    var currentPuzzle: PuzzleType = .threeByThree
    var isTrainerMode: Bool = false
    var currentTrainerSubset: TrainerSubset = .oll
    var currentCategory: String = "Normal"
    var showHistory: Bool = false

    // Timer state machine (owned permanently here so view updates never reset the clock!)
    private var timerMachine = TimerStateMachine()
    private var holdTask: Task<Void, Never>?
    private var inspectionTask: Task<Void, Never>?

    var timerPhase: TimerPhase = .idle
    var isTimerHighlighted: Bool = false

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

    // Toast feedback
    var toastMessage: String?

    private var scrambleTask: Task<Void, Never>?
    private var hintTask: Task<Void, Never>?

    var activePuzzleKey: String {
        isTrainerMode ? currentTrainerSubset.rawValue : currentPuzzle.rawValue
    }

    var isTimerChromeHidden: Bool {
        selectedMainTab == .timer && timerPhase.isChromeHidden
    }

    var isRunning: Bool { timerPhase.isRunning }
    var isInspecting: Bool { timerPhase.isInspecting }

    var headerTitle: String {
        isTrainerMode ? currentTrainerSubset.displayName : currentPuzzle.displayName
    }

    var headerSubtitle: String {
        currentCategory
    }

    var availableCategories: [String] {
        let existing = database.getAllSubtypes(for: activePuzzleKey)
        if existing.isEmpty {
            return ["Normal"]
        }
        return existing
    }

    var timerConfig: TimerConfig {
        let canStart = isTrainerMode
            ? (!trainerNeedsSelection && !isGeneratingScramble)
            : (!settings.scrambleEnabled || !isGeneratingScramble)
        return TimerConfig(
            inspectionEnabled: settings.inspectionEnabled,
            inspectionTime: settings.inspectionTime,
            inspectionAlertEnabled: settings.inspectionAlertEnabled,
            holdToStartEnabled: settings.holdToStartEnabled,
            startCueEnabled: settings.startCueEnabled,
            canStartScramble: canStart
        )
    }

    init(
        database: DatabaseManager,
        settings: AppSettings,
        puzzleScrambleGenerator: any PuzzleScrambleGenerating = DefaultPuzzleScrambleGenerator(),
        trainerScrambleGenerator: any TrainerScrambleGenerating = DefaultTrainerScrambleGenerator()
    ) {
        self.database = database
        self.settings = settings
        self.puzzleScrambleGenerator = puzzleScrambleGenerator
        self.trainerScrambleGenerator = trainerScrambleGenerator
        let initialPuzzle = PuzzleType(rawValue: settings.lastUsedPuzzle) ?? .threeByThree
        self.currentPuzzle = initialPuzzle
        self.currentCategory = Self.resolveCategory(database: database, settings: settings, puzzleKey: initialPuzzle.rawValue)

        Task.detached(priority: .utility) {
            KociembaSolver.warmUp()
        }

        reloadAllData()
        reloadAlgorithms(subset: .oll)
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

    // MARK: - Timer Actions (delegated to TimerStateMachine)

    func currentRunElapsedMillis(at now: Double) -> Int64 {
        timerMachine.elapsedMillis(at: now)
    }

    func handleTimerTouchDown() {
        let now = CACurrentMediaTime()
        let action = timerMachine.touchDown(at: now, config: timerConfig, currentScramble: currentScramble)
        syncTimerPublishedState()
        processTimerAction(action)
    }

    func handleTimerTouchUp() {
        let now = CACurrentMediaTime()
        let action = timerMachine.touchUp(at: now, config: timerConfig, currentScramble: currentScramble)
        syncTimerPublishedState()
        processTimerAction(action)
    }

    func handleTimerTouchCancelled() {
        let action = timerMachine.touchCancelled()
        syncTimerPublishedState()
        processTimerAction(action)
    }

    func cancelActiveSolve() {
        cancelTimerTasks()
        let action = timerMachine.cancel()
        syncTimerPublishedState()
        processTimerAction(action)
    }

    private func syncTimerPublishedState() {
        timerPhase = timerMachine.phase
        isTimerHighlighted = timerMachine.isHighlighted
    }

    private func processTimerAction(_ action: TimerAction) {
        switch action {
        case .none:
            break

        case .startHoldTimer:
            holdTask?.cancel()
            holdTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(500))
                guard let self, !Task.isCancelled else { return }
                if self.timerMachine.holdThresholdReached() {
                    self.syncTimerPublishedState()
                    InspectionFeedback.triggerReadyCue()
                }
            }

        case .cancelHoldTimer:
            holdTask?.cancel()
            holdTask = nil

        case .startInspection:
            holdTask?.cancel()
            holdTask = nil
            pbMessage = nil
            showQuickActions = false
            showUndoPenalty = false
            UIApplication.shared.isIdleTimerDisabled = true
            startInspectionLoop()

        case .inspectionWarning(let strong):
            InspectionFeedback.trigger(alertType: settings.inspectionAlertType, strong: strong)

        case .startSolve:
            cancelTimerTasks()
            pbMessage = nil
            isPersonalBestCelebration = false
            isPersonalWorstAlert = false
            showQuickActions = false
            showUndoPenalty = false
            UIApplication.shared.isIdleTimerDisabled = true
            if settings.scrambleEnabled || isTrainerMode {
                generateNewScramble()
            }

        case .stopSolve(let elapsedMs, let penalty, let scramble):
            cancelTimerTasks()
            UIApplication.shared.isIdleTimerDisabled = false
            recordSolve(elapsedMillis: elapsedMs, penalty: penalty, scramble: scramble)

        case .inspectionAutoDNF(let scramble):
            cancelTimerTasks()
            UIApplication.shared.isIdleTimerDisabled = false
            recordSolve(elapsedMillis: 0, penalty: .dnf, scramble: scramble)
            if settings.scrambleEnabled || isTrainerMode {
                generateNewScramble()
            }

        case .cancelled:
            cancelTimerTasks()
            UIApplication.shared.isIdleTimerDisabled = false
            displayedTimeMillis = 0
            displayedPenalty = .none
            showQuickActions = false
            showUndoPenalty = false
        }
    }

    private func startInspectionLoop() {
        inspectionTask?.cancel()
        inspectionTask = Task { @MainActor [weak self] in
            while let self, !Task.isCancelled {
                let action = self.timerMachine.tickInspection(at: CACurrentMediaTime(), config: self.timerConfig)
                self.syncTimerPublishedState()
                if action != .none {
                    self.processTimerAction(action)
                }
                if !self.timerPhase.isInspecting {
                    return
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    func cancelTimerTasks() {
        holdTask?.cancel()
        inspectionTask?.cancel()
        holdTask = nil
        inspectionTask = nil
    }

    // MARK: - Puzzle / Trainer / Category Selection

    func selectPuzzle(_ puzzle: PuzzleType) {
        cancelActiveSolve()
        isTrainerMode = false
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

    func selectTrainer(subset: TrainerSubset, switchToTimerTab: Bool = false) {
        cancelActiveSolve()
        isTrainerMode = true
        currentTrainerSubset = subset
        currentCategory = Self.resolveCategory(database: database, settings: settings, puzzleKey: subset.rawValue)
        showHistory = false
        isSelectionMode = false
        selectedSolveIDs.removeAll()
        resetTimerDisplay()
        reloadAllData()
        generateNewScramble()
        if switchToTimerTab {
            selectedMainTab = .timer
        }
    }

    func selectCategory(_ category: String) {
        cancelActiveSolve()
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

    func setShowHistory(_ history: Bool) {
        guard showHistory != history else { return }
        showHistory = history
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
        activeAlgSubset = subset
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
                currentScramble = "Select \(subset.rawValue) cases to start practicing."
                scrambleVisualState = nil
                isGeneratingScramble = false
                return
            }
            trainerNeedsSelection = false
            isGeneratingScramble = true
            let generator = trainerScrambleGenerator
            scrambleTask = Task { @MainActor [weak self] in
                let result = await Task.detached(priority: .userInitiated) { () -> (String, PuzzleVisualState) in
                    let scr = generator.generateScramble(subset: subset, selectedCases: selected) ?? ""
                    let visual = PuzzleVisualState.simulate(puzzle: .threeByThree, scramble: scr)
                    return (scr, visual)
                }.value
                guard !Task.isCancelled, let self else { return }
                self.currentScramble = result.0
                self.scrambleVisualState = result.1
                self.isGeneratingScramble = false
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
        let generator = puzzleScrambleGenerator

        scrambleTask = Task { @MainActor [weak self] in
            let result = await Task.detached(priority: .userInitiated) { () -> (String, PuzzleVisualState) in
                let scr = generator.generateScramble(for: puzzle)
                let visual = PuzzleVisualState.simulate(puzzle: puzzle, scramble: scr)
                return (scr, visual)
            }.value
            guard !Task.isCancelled, let self else { return }
            self.currentScramble = result.0
            self.scrambleVisualState = result.1
            self.isGeneratingScramble = false
            self.canShowHint = showHints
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

        hintTask = Task { @MainActor [weak self] in
            let text = await Task.detached(priority: .userInitiated) { () -> String in
                let activeFaces = faces.isEmpty ? Set<CubeFace>([.top]) : faces
                var parts = [CrossSolver.optimalCrossTip(scramble: scramble, enabledFaces: activeFaces)]
                if includeXCross {
                    parts.append(XCrossSolver.optimalXCrossTip(scramble: scramble, enabledFaces: activeFaces))
                }
                return parts.filter { !$0.isEmpty }.joined(separator: "\n\n")
            }.value
            guard !Task.isCancelled, let self else { return }
            self.crossHintText = text
            self.isComputingHint = false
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
        InspectionFeedback.triggerReadyCue()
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
        showToast("Session archived")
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
