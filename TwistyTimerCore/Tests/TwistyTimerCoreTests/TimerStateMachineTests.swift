import XCTest
@testable import TwistyTimerCore

final class TimerStateMachineTests: XCTestCase {
    func testDirectStartAndStopNeverUsesUptime() {
        var machine = TimerStateMachine()
        let config = TimerConfig(inspectionEnabled: false, holdToStartEnabled: false, startCueEnabled: true)
        let uptime: Double = 1_476_000.0 // ~410 hours

        // Idle elapsed must always be 0
        XCTAssertEqual(0, machine.elapsedMillis(at: uptime))

        let downAction = machine.touchDown(at: uptime, config: config, currentScramble: "R U R'")
        XCTAssertEqual(.none, downAction)
        XCTAssertEqual(.ready, machine.phase)
        XCTAssertTrue(machine.isHighlighted)

        // Start happens on release at uptime + 0.2
        let upAction = machine.touchUp(at: uptime + 0.2, config: config, currentScramble: "R U R'")
        XCTAssertEqual(.startSolve, upAction)
        XCTAssertEqual(.running, machine.phase)
        XCTAssertEqual(0, machine.elapsedMillis(at: uptime + 0.2))

        // At +1.234s it must read 1234ms, never 410h
        XCTAssertEqual(1234, machine.elapsedMillis(at: uptime + 1.434))

        // Stop succeeds after 80ms guard
        let stopAction = machine.touchDown(at: uptime + 1.434, config: config, currentScramble: "F U F'")
        XCTAssertEqual(.stopSolve(elapsedMillis: 1234, penalty: .none, scramble: "R U R'"), stopAction)
        XCTAssertEqual(.idle, machine.phase)
        XCTAssertEqual(0, machine.elapsedMillis(at: uptime + 5.0))
    }

    func testMinimumRunGuardIgnoresAccidentalStop() {
        var machine = TimerStateMachine()
        let config = TimerConfig()
        machine.touchDown(at: 100.0, config: config, currentScramble: "U")
        machine.touchUp(at: 100.0, config: config, currentScramble: "U")

        let tooEarly = machine.touchDown(at: 100.04, config: config, currentScramble: "U")
        XCTAssertEqual(.none, tooEarly)
        XCTAssertEqual(.running, machine.phase)

        let validStop = machine.touchDown(at: 100.12, config: config, currentScramble: "U")
        XCTAssertEqual(.stopSolve(elapsedMillis: 120, penalty: .none, scramble: "U"), validStop)
    }

    func testHoldToStartEarlyReleaseCancels() {
        var machine = TimerStateMachine()
        let config = TimerConfig(holdToStartEnabled: true)

        XCTAssertEqual(.startHoldTimer, machine.touchDown(at: 10.0, config: config, currentScramble: "R"))
        XCTAssertEqual(.holding, machine.phase)

        // Release before threshold
        XCTAssertEqual(.cancelHoldTimer, machine.touchUp(at: 10.2, config: config, currentScramble: "R"))
        XCTAssertEqual(.idle, machine.phase)

        // Hold past threshold
        XCTAssertEqual(.startHoldTimer, machine.touchDown(at: 11.0, config: config, currentScramble: "R"))
        XCTAssertTrue(machine.holdThresholdReached())
        XCTAssertEqual(.ready, machine.phase)
        XCTAssertTrue(machine.isHighlighted)

        XCTAssertEqual(.startSolve, machine.touchUp(at: 11.6, config: config, currentScramble: "R"))
        XCTAssertEqual(.running, machine.phase)
        XCTAssertEqual(250, machine.elapsedMillis(at: 11.85))
    }

    func testInspectionWarningsPlusTwoAutoDNFAndNoImmediateRestart() {
        var machine = TimerStateMachine()
        let config = TimerConfig(inspectionEnabled: true, inspectionTime: 15, inspectionAlertEnabled: true)

        // First tap-up starts inspection
        XCTAssertEqual(.none, machine.touchDown(at: 50.0, config: config, currentScramble: "L"))
        XCTAssertEqual(.startInspection(totalSeconds: 15), machine.touchUp(at: 50.0, config: config, currentScramble: "L"))
        XCTAssertTrue(machine.phase.isInspecting)

        // 8s warning fires once
        XCTAssertEqual(.inspectionWarning(strong: false), machine.tickInspection(at: 58.1, config: config))
        XCTAssertEqual(.none, machine.tickInspection(at: 58.5, config: config))

        // 12s warning fires once
        XCTAssertEqual(.inspectionWarning(strong: true), machine.tickInspection(at: 62.1, config: config))
        XCTAssertEqual(.none, machine.tickInspection(at: 62.5, config: config))

        // +2 window (15..17s)
        XCTAssertEqual(.none, machine.tickInspection(at: 65.5, config: config))
        if case .inspecting(_, let isPlusTwo, _) = machine.phase {
            XCTAssertTrue(isPlusTwo)
        } else {
            XCTFail("Expected inspecting +2 phase")
        }

        // Start during +2 window carries penalty
        machine.touchDown(at: 65.7, config: config, currentScramble: "L")
        XCTAssertEqual(.startSolve, machine.touchUp(at: 65.8, config: config, currentScramble: "L"))
        let stop = machine.touchDown(at: 70.8, config: config, currentScramble: "F")
        XCTAssertEqual(.stopSolve(elapsedMillis: 5000, penalty: .plusTwo, scramble: "L"), stop)

        // Finger-up after stopping MUST NOT start a new inspection!
        XCTAssertEqual(.none, machine.touchUp(at: 70.9, config: config, currentScramble: "F"))
        XCTAssertEqual(.idle, machine.phase)

        // Auto-DNF test
        machine.touchDown(at: 80.0, config: config, currentScramble: "D")
        machine.touchUp(at: 80.0, config: config, currentScramble: "D")
        XCTAssertEqual(.inspectionAutoDNF(scramble: "D"), machine.tickInspection(at: 97.1, config: config))
        XCTAssertEqual(.idle, machine.phase)

        // Auto-DNF happened while no finger was down, so the next press starts inspection.
        XCTAssertEqual(.none, machine.touchDown(at: 98.0, config: config, currentScramble: "F"))
        XCTAssertEqual(.startInspection(totalSeconds: 15), machine.touchUp(at: 98.0, config: config, currentScramble: "F"))
    }

    func testAutoDNFSwallowsReleaseOnlyWhenFingerWasAlreadyDown() {
        var machine = TimerStateMachine()
        let config = TimerConfig(
            inspectionEnabled: true,
            inspectionTime: 15,
            holdToStartEnabled: true
        )

        machine.touchDown(at: 0.0, config: config, currentScramble: "R")
        XCTAssertEqual(.startInspection(totalSeconds: 15), machine.touchUp(at: 0.0, config: config, currentScramble: "R"))

        XCTAssertEqual(.startHoldTimer, machine.touchDown(at: 16.5, config: config, currentScramble: "R"))
        XCTAssertTrue(machine.holdThresholdReached())
        XCTAssertEqual(.inspectionAutoDNF(scramble: "R"), machine.tickInspection(at: 17.1, config: config))

        // This release belongs to the touch that was held through the DNF.
        XCTAssertEqual(.none, machine.touchUp(at: 17.2, config: config, currentScramble: "F"))

        // The following, separate press is not consumed.
        XCTAssertEqual(.none, machine.touchDown(at: 18.0, config: config, currentScramble: "F"))
        XCTAssertEqual(.startInspection(totalSeconds: 15), machine.touchUp(at: 18.0, config: config, currentScramble: "F"))
    }

    func testCancelResetsCleanly() {
        var machine = TimerStateMachine()
        let config = TimerConfig()
        machine.touchDown(at: 10.0, config: config, currentScramble: "U")
        machine.touchUp(at: 10.0, config: config, currentScramble: "U")
        XCTAssertEqual(.cancelled, machine.cancel())
        XCTAssertEqual(.idle, machine.phase)
        XCTAssertNil(machine.runStartTime)
        XCTAssertEqual(0, machine.elapsedMillis(at: 15.0))
    }
}
