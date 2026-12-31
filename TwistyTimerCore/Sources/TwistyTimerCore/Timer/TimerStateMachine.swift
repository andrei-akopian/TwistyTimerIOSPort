import Foundation

public enum TimerPhase: Equatable, Sendable {
    case idle
    case holding
    case ready
    case inspecting(secondsRemaining: Int, isPlusTwo: Bool, warningLevel: Int)
    case running

    public var isInspecting: Bool {
        if case .inspecting = self { return true }
        return false
    }

    public var isRunning: Bool {
        self == .running
    }

    public var isChromeHidden: Bool {
        switch self {
        case .ready, .inspecting, .running:
            return true
        case .idle, .holding:
            return false
        }
    }
}

public enum TimerAction: Equatable, Sendable {
    case none
    case startHoldTimer
    case cancelHoldTimer
    case startInspection(totalSeconds: Int)
    case inspectionWarning(strong: Bool)
    case startSolve
    case stopSolve(elapsedMillis: Int, penalty: Penalty, scramble: String)
    case inspectionAutoDNF(scramble: String)
    case cancelled
}

public struct TimerConfig: Equatable, Sendable {
    public var inspectionEnabled: Bool
    public var inspectionTime: Int
    public var inspectionAlertEnabled: Bool
    public var holdToStartEnabled: Bool
    public var startCueEnabled: Bool
    public var canStartScramble: Bool
    public var minimumRunSeconds: Double
    public var holdThresholdSeconds: Double

    public init(
        inspectionEnabled: Bool = false,
        inspectionTime: Int = 15,
        inspectionAlertEnabled: Bool = false,
        holdToStartEnabled: Bool = false,
        startCueEnabled: Bool = false,
        canStartScramble: Bool = true,
        minimumRunSeconds: Double = 0.08,
        holdThresholdSeconds: Double = 0.5
    ) {
        self.inspectionEnabled = inspectionEnabled
        self.inspectionTime = inspectionTime
        self.inspectionAlertEnabled = inspectionAlertEnabled
        self.holdToStartEnabled = holdToStartEnabled
        self.startCueEnabled = startCueEnabled
        self.canStartScramble = canStartScramble
        self.minimumRunSeconds = minimumRunSeconds
        self.holdThresholdSeconds = holdThresholdSeconds
    }
}

/// Pure, testable speedcubing timer state machine.
///
/// Tracks `runStartTime` and `inspectionStartTime` as optionals (`nil` when inactive)
/// so elapsed time can never accidentally subtract `0` from monotonic system uptime.
public struct TimerStateMachine: Sendable {
    public private(set) var phase: TimerPhase = .idle
    public private(set) var runStartTime: Double?
    public private(set) var inspectionStartTime: Double?
    public private(set) var pendingInspectionPenalty: Penalty = .none
    public private(set) var solveScramble: String = ""
    public private(set) var isHighlighted: Bool = false

    private var didFireFirstWarning: Bool = false
    private var didFireSecondWarning: Bool = false
    private var holdingDNF: Bool = false
    private var isTouchDown: Bool = false
    private var justStoppedSolve: Bool = false
    private var holdCancelled: Bool = false

    public init() {}

    public func elapsedMillis(at now: Double) -> Int64 {
        guard phase == .running, let start = runStartTime else {
            return 0
        }
        return max(0, Int64(((now - start) * 1000.0).rounded()))
    }

    @discardableResult
    public mutating func touchDown(
        at now: Double,
        config: TimerConfig,
        currentScramble: String
    ) -> TimerAction {
        if holdingDNF {
            return .none
        }
        isTouchDown = true

        switch phase {
        case .running:
            guard let start = runStartTime else { return .none }
            let elapsed = now - start
            guard elapsed >= config.minimumRunSeconds else {
                return .none
            }
            let elapsedMs = max(0, Int((elapsed * 1000.0).rounded()))
            let pen = pendingInspectionPenalty
            let scr = solveScramble
            phase = .idle
            runStartTime = nil
            inspectionStartTime = nil
            pendingInspectionPenalty = .none
            solveScramble = ""
            isHighlighted = false
            justStoppedSolve = true
            return .stopSolve(elapsedMillis: elapsedMs, penalty: pen, scramble: scr)

        case .inspecting:
            if config.holdToStartEnabled {
                holdCancelled = false
                return .startHoldTimer
            } else if config.startCueEnabled {
                isHighlighted = true
            }
            return .none

        case .idle:
            guard config.canStartScramble else { return .none }
            if config.inspectionEnabled {
                // Touch-up starts inspection; don't enter holding/ready on touch-down.
                return .none
            }
            if config.holdToStartEnabled {
                holdCancelled = false
                phase = .holding
                return .startHoldTimer
            } else {
                phase = .ready
                if config.startCueEnabled {
                    isHighlighted = true
                }
                return .none
            }

        case .holding, .ready:
            return .none
        }
    }

    @discardableResult
    public mutating func holdThresholdReached() -> Bool {
        guard !holdCancelled else { return false }
        switch phase {
        case .holding:
            isHighlighted = true
            phase = .ready
            return true
        case .inspecting:
            isHighlighted = true
            return true
        default:
            return false
        }
    }

    @discardableResult
    public mutating func touchUp(
        at now: Double,
        config: TimerConfig,
        currentScramble: String
    ) -> TimerAction {
        defer { isTouchDown = false }

        if justStoppedSolve {
            justStoppedSolve = false
            return .none
        }

        if holdingDNF {
            holdingDNF = false
            return .none
        }

        switch phase {
        case .holding:
            holdCancelled = true
            phase = .idle
            isHighlighted = false
            return .cancelHoldTimer

        case .ready:
            startRun(at: now, penalty: .none, scramble: currentScramble)
            return .startSolve

        case .inspecting(_, let isPlusTwo, _):
            if config.holdToStartEnabled {
                if isHighlighted {
                    let pen: Penalty = isPlusTwo ? .plusTwo : .none
                    startRun(at: now, penalty: pen, scramble: currentScramble)
                    return .startSolve
                } else {
                    holdCancelled = true
                    return .cancelHoldTimer
                }
            } else {
                let pen: Penalty = isPlusTwo ? .plusTwo : .none
                startRun(at: now, penalty: pen, scramble: currentScramble)
                return .startSolve
            }

        case .idle:
            if config.inspectionEnabled && config.canStartScramble {
                beginInspection(at: now, totalSeconds: config.inspectionTime, scramble: currentScramble)
                return .startInspection(totalSeconds: config.inspectionTime)
            }
            return .none

        case .running:
            return .none
        }
    }

    @discardableResult
    public mutating func touchCancelled() -> TimerAction {
        isTouchDown = false
        holdingDNF = false
        holdCancelled = true
        isHighlighted = false
        justStoppedSolve = false
        if phase == .holding || phase == .ready {
            phase = .idle
        }
        return .cancelHoldTimer
    }

    @discardableResult
    public mutating func tickInspection(
        at now: Double,
        config: TimerConfig
    ) -> TimerAction {
        guard case .inspecting = phase, let start = inspectionStartTime else {
            return .none
        }

        let total = config.inspectionTime
        let elapsed = max(0, now - start)
        let warn1 = total == 15 ? 8 : Int(Double(total) * 0.5)
        let warn2 = total == 15 ? 12 : Int(Double(total) * 0.8)

        var emittedWarning: TimerAction = .none
        if config.inspectionAlertEnabled {
            if !didFireFirstWarning && elapsed >= Double(warn1) {
                didFireFirstWarning = true
                emittedWarning = .inspectionWarning(strong: false)
            } else if !didFireSecondWarning && elapsed >= Double(warn2) {
                didFireSecondWarning = true
                emittedWarning = .inspectionWarning(strong: true)
            }
        }

        if elapsed >= Double(total + 2) {
            let scr = solveScramble
            // Only swallow a release if the finger was already down when inspection expired.
            // Otherwise the next press must be allowed to start the next solve.
            holdingDNF = isTouchDown
            phase = .idle
            inspectionStartTime = nil
            runStartTime = nil
            pendingInspectionPenalty = .none
            solveScramble = ""
            isHighlighted = false
            return .inspectionAutoDNF(scramble: scr)
        } else if elapsed >= Double(total) {
            phase = .inspecting(secondsRemaining: 0, isPlusTwo: true, warningLevel: 2)
        } else {
            let remaining = max(1, total - Int(elapsed))
            let warningLevel = didFireSecondWarning ? 2 : (didFireFirstWarning ? 1 : 0)
            phase = .inspecting(secondsRemaining: remaining, isPlusTwo: false, warningLevel: warningLevel)
        }

        return emittedWarning
    }

    @discardableResult
    public mutating func cancel() -> TimerAction {
        holdCancelled = true
        holdingDNF = false
        isTouchDown = false
        justStoppedSolve = false
        isHighlighted = false
        didFireFirstWarning = false
        didFireSecondWarning = false
        phase = .idle
        runStartTime = nil
        inspectionStartTime = nil
        pendingInspectionPenalty = .none
        solveScramble = ""
        return .cancelled
    }

    private mutating func beginInspection(at now: Double, totalSeconds: Int, scramble: String) {
        holdCancelled = true
        isHighlighted = false
        didFireFirstWarning = false
        didFireSecondWarning = false
        inspectionStartTime = now
        runStartTime = nil
        pendingInspectionPenalty = .none
        solveScramble = scramble
        phase = .inspecting(secondsRemaining: totalSeconds, isPlusTwo: false, warningLevel: 0)
    }

    private mutating func startRun(at now: Double, penalty: Penalty, scramble: String) {
        holdCancelled = true
        isHighlighted = false
        didFireFirstWarning = false
        didFireSecondWarning = false
        inspectionStartTime = nil
        runStartTime = now
        pendingInspectionPenalty = penalty
        solveScramble = scramble
        phase = .running
    }
}
