import Foundation
import Observation
import TwistyTimerCore

@Observable
final class AppSettings {
    private let defaults: UserDefaults

    // MARK: - Theme & Visual Style
    var themeId: String {
        didSet { defaults.set(themeId, forKey: Keys.theme) }
    }
    var textStyleId: String {
        didSet { defaults.set(textStyleId, forKey: Keys.textStyle) }
    }
    var colorScheme: ColorSchemeConfig {
        didSet {
            defaults.set(colorScheme.top, forKey: Keys.cubeTop)
            defaults.set(colorScheme.left, forKey: Keys.cubeLeft)
            defaults.set(colorScheme.front, forKey: Keys.cubeFront)
            defaults.set(colorScheme.right, forKey: Keys.cubeRight)
            defaults.set(colorScheme.back, forKey: Keys.cubeBack)
            defaults.set(colorScheme.down, forKey: Keys.cubeDown)
        }
    }

    // MARK: - Navigation Persistence
    var lastUsedPuzzle: String {
        didSet { defaults.set(lastUsedPuzzle, forKey: Keys.lastUsedPuzzle) }
    }

    // MARK: - Inspection
    var inspectionEnabled: Bool {
        didSet { defaults.set(inspectionEnabled, forKey: Keys.inspectionEnabled) }
    }
    var inspectionTime: Int {
        didSet { defaults.set(max(5, min(60, inspectionTime)), forKey: Keys.inspectionTime) }
    }
    var inspectionAlertEnabled: Bool {
        didSet { defaults.set(inspectionAlertEnabled, forKey: Keys.inspectionAlertEnabled) }
    }
    /// `"vibration"`, `"sound"`, or `"both"`
    var inspectionAlertType: String {
        didSet { defaults.set(inspectionAlertType, forKey: Keys.inspectionAlertType) }
    }

    // MARK: - Timer Behavior
    var manualEntryEnabled: Bool {
        didSet { defaults.set(manualEntryEnabled, forKey: Keys.manualEntryEnabled) }
    }
    var startCueEnabled: Bool {
        didSet { defaults.set(startCueEnabled, forKey: Keys.startCueEnabled) }
    }
    var holdToStartEnabled: Bool {
        didSet { defaults.set(holdToStartEnabled, forKey: Keys.holdToStartEnabled) }
    }
    var backCancelEnabled: Bool {
        didSet { defaults.set(backCancelEnabled, forKey: Keys.backCancelEnabled) }
    }
    var scrambleEnabled: Bool {
        didSet { defaults.set(scrambleEnabled, forKey: Keys.scrambleEnabled) }
    }
    var showScrambleHints: Bool {
        didSet { defaults.set(showScrambleHints, forKey: Keys.showScrambleHints) }
    }
    var showScrambleXCrossHints: Bool {
        didSet { defaults.set(showScrambleXCrossHints, forKey: Keys.showScrambleXCrossHints) }
    }
    var crossHintFaces: Set<CubeFace> {
        didSet {
            defaults.set(crossHintFaces.contains(.top), forKey: Keys.crossHintTop)
            defaults.set(crossHintFaces.contains(.left), forKey: Keys.crossHintLeft)
            defaults.set(crossHintFaces.contains(.front), forKey: Keys.crossHintFront)
            defaults.set(crossHintFaces.contains(.right), forKey: Keys.crossHintRight)
            defaults.set(crossHintFaces.contains(.back), forKey: Keys.crossHintBack)
            defaults.set(crossHintFaces.contains(.down), forKey: Keys.crossHintDown)
        }
    }
    var showBestTimeAlert: Bool {
        didSet { defaults.set(showBestTimeAlert, forKey: Keys.showBestTime) }
    }
    var showAverageRecordEnabled: Bool {
        didSet { defaults.set(showAverageRecordEnabled, forKey: Keys.showAverageRecord) }
    }
    var showWorstTimeAlert: Bool {
        didSet { defaults.set(showWorstTimeAlert, forKey: Keys.showWorstTime) }
    }
    var animationDurationMs: Int {
        didSet { defaults.set(max(0, min(600, animationDurationMs)), forKey: Keys.animationDuration) }
    }

    // MARK: - Timer Appearance
    var showScrambleImage: Bool {
        didSet { defaults.set(showScrambleImage, forKey: Keys.showScrambleImage) }
    }
    var showSessionStats: Bool {
        didSet { defaults.set(showSessionStats, forKey: Keys.showSessionStats) }
    }
    var showQuickActions: Bool {
        didSet { defaults.set(showQuickActions, forKey: Keys.showQuickActions) }
    }
    var hideTimeWhileRunning: Bool {
        didSet { defaults.set(hideTimeWhileRunning, forKey: Keys.hideTimeWhileRunning) }
    }
    var showScrambleBackground: Bool {
        didSet { defaults.set(showScrambleBackground, forKey: Keys.showScrambleBackground) }
    }
    var showCentiseconds: Bool {
        didSet { defaults.set(showCentiseconds, forKey: Keys.showCentiseconds) }
    }
    var scrambleTextSizePercent: Int {
        didSet { defaults.set(max(60, min(180, scrambleTextSizePercent)), forKey: Keys.scrambleTextSize) }
    }
    var advancedTimerSettingsEnabled: Bool {
        didSet { defaults.set(advancedTimerSettingsEnabled, forKey: Keys.advancedEnabled) }
    }
    var timerTextSizePercent: Int {
        didSet { defaults.set(max(50, min(180, timerTextSizePercent)), forKey: Keys.timerTextSize) }
    }
    var scrambleImageSizePercent: Int {
        didSet { defaults.set(max(50, min(180, scrambleImageSizePercent)), forKey: Keys.scrambleImageSize) }
    }

    // MARK: - General / Stats / List
    var tabSwipingEnabled: Bool {
        didSet { defaults.set(tabSwipingEnabled, forKey: Keys.tabSwipingEnabled) }
    }
    var transparentHeaderBackground: Bool {
        didSet { defaults.set(transparentHeaderBackground, forKey: Keys.menuBackground) }
    }
    var statTrimSizePercent: Int {
        didSet { defaults.set(max(0, min(40, statTrimSizePercent)), forKey: Keys.statTrimSize) }
    }
    var showClearButton: Bool {
        didSet { defaults.set(showClearButton, forKey: Keys.showClearButton) }
    }

    var activeTheme: AppTheme {
        AppTheme.theme(withId: themeId)
    }

    var activeTextStyle: TimerTextStyle {
        TimerTextStyle.style(withId: textStyleId)
    }

    var animationDuration: Double {
        Double(animationDurationMs) / 1000.0
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Keys.theme: AppTheme.defaultThemeId,
            Keys.textStyle: "default",
            Keys.cubeTop: "FFFFFF",
            Keys.cubeLeft: "FF8B24",
            Keys.cubeFront: "02D040",
            Keys.cubeRight: "EC0000",
            Keys.cubeBack: "304FFE",
            Keys.cubeDown: "FDD835",
            Keys.lastUsedPuzzle: PuzzleType.threeByThree.rawValue,
            Keys.inspectionEnabled: false,
            Keys.inspectionTime: 15,
            Keys.inspectionAlertEnabled: false,
            Keys.inspectionAlertType: "vibration",
            Keys.manualEntryEnabled: false,
            Keys.startCueEnabled: false,
            Keys.holdToStartEnabled: false,
            Keys.backCancelEnabled: true,
            Keys.scrambleEnabled: true,
            Keys.showScrambleHints: true,
            Keys.showScrambleXCrossHints: false,
            Keys.crossHintTop: true,
            Keys.crossHintLeft: false,
            Keys.crossHintFront: false,
            Keys.crossHintRight: false,
            Keys.crossHintBack: false,
            Keys.crossHintDown: false,
            Keys.showBestTime: true,
            Keys.showAverageRecord: true,
            Keys.showWorstTime: false,
            Keys.animationDuration: 250,
            Keys.showScrambleImage: true,
            Keys.showSessionStats: true,
            Keys.showQuickActions: true,
            Keys.hideTimeWhileRunning: false,
            Keys.showScrambleBackground: false,
            Keys.showCentiseconds: true,
            Keys.scrambleTextSize: 100,
            Keys.advancedEnabled: false,
            Keys.timerTextSize: 100,
            Keys.scrambleImageSize: 100,
            Keys.tabSwipingEnabled: true,
            Keys.menuBackground: false,
            Keys.statTrimSize: 5,
            Keys.showClearButton: false,
        ])

        self.themeId = defaults.string(forKey: Keys.theme) ?? AppTheme.defaultThemeId
        self.textStyleId = defaults.string(forKey: Keys.textStyle) ?? "default"
        self.colorScheme = ColorSchemeConfig(
            top: defaults.string(forKey: Keys.cubeTop) ?? "FFFFFF",
            left: defaults.string(forKey: Keys.cubeLeft) ?? "FF8B24",
            front: defaults.string(forKey: Keys.cubeFront) ?? "02D040",
            right: defaults.string(forKey: Keys.cubeRight) ?? "EC0000",
            back: defaults.string(forKey: Keys.cubeBack) ?? "304FFE",
            down: defaults.string(forKey: Keys.cubeDown) ?? "FDD835"
        )
        self.lastUsedPuzzle = defaults.string(forKey: Keys.lastUsedPuzzle) ?? PuzzleType.threeByThree.rawValue
        self.inspectionEnabled = defaults.bool(forKey: Keys.inspectionEnabled)
        self.inspectionTime = defaults.integer(forKey: Keys.inspectionTime)
        self.inspectionAlertEnabled = defaults.bool(forKey: Keys.inspectionAlertEnabled)
        self.inspectionAlertType = defaults.string(forKey: Keys.inspectionAlertType) ?? "vibration"
        self.manualEntryEnabled = defaults.bool(forKey: Keys.manualEntryEnabled)
        self.startCueEnabled = defaults.bool(forKey: Keys.startCueEnabled)
        self.holdToStartEnabled = defaults.bool(forKey: Keys.holdToStartEnabled)
        self.backCancelEnabled = defaults.bool(forKey: Keys.backCancelEnabled)
        self.scrambleEnabled = defaults.bool(forKey: Keys.scrambleEnabled)
        self.showScrambleHints = defaults.bool(forKey: Keys.showScrambleHints)
        self.showScrambleXCrossHints = defaults.bool(forKey: Keys.showScrambleXCrossHints)

        var faces: Set<CubeFace> = []
        if defaults.bool(forKey: Keys.crossHintTop) { faces.insert(.top) }
        if defaults.bool(forKey: Keys.crossHintLeft) { faces.insert(.left) }
        if defaults.bool(forKey: Keys.crossHintFront) { faces.insert(.front) }
        if defaults.bool(forKey: Keys.crossHintRight) { faces.insert(.right) }
        if defaults.bool(forKey: Keys.crossHintBack) { faces.insert(.back) }
        if defaults.bool(forKey: Keys.crossHintDown) { faces.insert(.down) }
        self.crossHintFaces = faces

        self.showBestTimeAlert = defaults.bool(forKey: Keys.showBestTime)
        self.showAverageRecordEnabled = defaults.bool(forKey: Keys.showAverageRecord)
        self.showWorstTimeAlert = defaults.bool(forKey: Keys.showWorstTime)
        self.animationDurationMs = defaults.integer(forKey: Keys.animationDuration)
        self.showScrambleImage = defaults.bool(forKey: Keys.showScrambleImage)
        self.showSessionStats = defaults.bool(forKey: Keys.showSessionStats)
        self.showQuickActions = defaults.bool(forKey: Keys.showQuickActions)
        self.hideTimeWhileRunning = defaults.bool(forKey: Keys.hideTimeWhileRunning)
        self.showScrambleBackground = defaults.bool(forKey: Keys.showScrambleBackground)
        self.showCentiseconds = defaults.bool(forKey: Keys.showCentiseconds)
        self.scrambleTextSizePercent = defaults.integer(forKey: Keys.scrambleTextSize)
        self.advancedTimerSettingsEnabled = defaults.bool(forKey: Keys.advancedEnabled)
        self.timerTextSizePercent = defaults.integer(forKey: Keys.timerTextSize)
        self.scrambleImageSizePercent = defaults.integer(forKey: Keys.scrambleImageSize)
        self.tabSwipingEnabled = defaults.bool(forKey: Keys.tabSwipingEnabled)
        self.transparentHeaderBackground = defaults.bool(forKey: Keys.menuBackground)
        self.statTrimSizePercent = defaults.integer(forKey: Keys.statTrimSize)
        self.showClearButton = defaults.bool(forKey: Keys.showClearButton)
    }

    func lastCategory(for puzzleKey: String) -> String {
        defaults.string(forKey: Keys.lastUsedCategory + puzzleKey) ?? "Normal"
    }

    func setLastCategory(_ category: String, for puzzleKey: String) {
        defaults.set(category, forKey: Keys.lastUsedCategory + puzzleKey)
    }

    func trainerSelectedCases(subset: TrainerSubset, category: String) -> Set<String> {
        let key = TrainerScrambler.storageKey(subset: subset, category: category)
        return Set(defaults.stringArray(forKey: key) ?? [])
    }

    func setTrainerSelectedCases(_ cases: Set<String>, subset: TrainerSubset, category: String) {
        let key = TrainerScrambler.storageKey(subset: subset, category: category)
        defaults.set(Array(cases), forKey: key)
    }

    func renameTrainerCategory(subset: TrainerSubset, from oldName: String, to newName: String) {
        let existing = trainerSelectedCases(subset: subset, category: oldName)
        defaults.removeObject(forKey: TrainerScrambler.storageKey(subset: subset, category: oldName))
        setTrainerSelectedCases(existing, subset: subset, category: newName)
    }

    func resetColorScheme() {
        colorScheme = .resetDefaults
    }

    private enum Keys {
        static let theme = "theme"
        static let textStyle = "pk_text_style"
        static let cubeTop = "cubeTop"
        static let cubeLeft = "cubeLeft"
        static let cubeFront = "cubeFront"
        static let cubeRight = "cubeRight"
        static let cubeBack = "cubeBack"
        static let cubeDown = "cubeDown"
        static let lastUsedPuzzle = "lastUsedPuzzle"
        static let lastUsedCategory = "savedSubtype"
        static let inspectionEnabled = "inspectionEnabled"
        static let inspectionTime = "inspectionTime"
        static let inspectionAlertEnabled = "inspectionAlertEnabled"
        static let inspectionAlertType = "inspectionAlertType"
        static let manualEntryEnabled = "pk_enable_manual_entry"
        static let startCueEnabled = "startCue"
        static let holdToStartEnabled = "holdEnabled"
        static let backCancelEnabled = "backCancelEnabled"
        static let scrambleEnabled = "scrambleEnabled"
        static let showScrambleHints = "showHints"
        static let showScrambleXCrossHints = "showHintsXCross"
        static let crossHintTop = "crossHintTopEnabled"
        static let crossHintLeft = "crossHintLeftEnabled"
        static let crossHintFront = "crossHintFrontEnabled"
        static let crossHintRight = "crossHintRightEnabled"
        static let crossHintBack = "crossHintBackEnabled"
        static let crossHintDown = "crossHintDownEnabled"
        static let showBestTime = "bestSolveEnabled"
        static let showAverageRecord = "averageRecordsEnabled"
        static let showWorstTime = "worstSolveEnabled"
        static let animationDuration = "timerAnimationDuration"
        static let showScrambleImage = "scrambleImageEnabled"
        static let showSessionStats = "sessionStatsEnabled"
        static let showQuickActions = "buttonsEnabled"
        static let hideTimeWhileRunning = "hideTimeEnabled"
        static let showScrambleBackground = "showScrambleBackground"
        static let showCentiseconds = "millisecondsEnabled"
        static let scrambleTextSize = "scrambleTextSize"
        static let advancedEnabled = "enableAdvanced"
        static let timerTextSize = "timerTextSize"
        static let scrambleImageSize = "scrambleImageSize"
        static let tabSwipingEnabled = "pagerEnabled"
        static let menuBackground = "pkMenuBackground"
        static let statTrimSize = "pk_stat_trim_size"
        static let showClearButton = "clearEnabled"
    }
}
