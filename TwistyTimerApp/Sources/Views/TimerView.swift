import SwiftUI
import TwistyTimerCore
import UIKit

struct TimerView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var runStartTime: CFTimeInterval = 0
    @State private var inspectionStartTime: CFTimeInterval = 0
    @State private var inspectionTask: Task<Void, Never>?
    @State private var holdTask: Task<Void, Never>?
    @State private var holdCancelled: Bool = false
    @State private var isHighlighted: Bool = false
    @State private var didFireFirstWarning: Bool = false
    @State private var didFireSecondWarning: Bool = false
    @State private var holdingDNF: Bool = false
    @State private var rippleScale: CGFloat = 0.6
    @State private var rippleOpacity: Double = 0
    @State private var showEditScramble: Bool = false
    @State private var editScrambleText: String = ""
    @State private var showCommentAlert: Bool = false
    @State private var commentText: String = ""
    @State private var showDeleteConfirm: Bool = false
    @State private var pendingInspectionPenalty: Penalty = .none
    @State private var solveScramble: String = ""

    private var timerTextColor: Color {
        if isHighlighted || viewModel.timerPhase == .ready {
            return settings.activeTheme.accentColor
        }
        return settings.activeTheme.timerTextColor(style: settings.activeTextStyle)
    }

    private var baseTimerFontSize: CGFloat {
        let scale = settings.advancedTimerSettingsEnabled ? CGFloat(settings.timerTextSizePercent) / 100.0 : 1.0
        return 76 * scale
    }

    var body: some View {
        let theme = settings.activeTheme
        let isHiddenWhileRunning = viewModel.timerPhase == .running || viewModel.timerPhase == .ready || isInspecting

        ZStack {
            // PB ripple animation
            Circle()
                .stroke(theme.accentColor.opacity(rippleOpacity), lineWidth: 4)
                .scaleEffect(rippleScale)
                .allowsHitTesting(false)

            // Full-area touch surface for starting/stopping
            TimerTouchView(
                onTouchDown: handleTouchDown,
                onTouchUp: handleTouchUp,
                onTouchCancelled: handleTouchCancelled
            )
            .ignoresSafeArea()

            VStack(spacing: 8) {
                // Scramble box
                if (settings.scrambleEnabled || viewModel.isTrainerMode) && !isHiddenWhileRunning {
                    scrambleCard(theme: theme)
                        .padding(.horizontal, 14)
                        .padding(.top, 10)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // PB / PW Banner
                if let pbMsg = viewModel.pbMessage, !isHiddenWhileRunning {
                    HStack(spacing: 6) {
                        Image(systemName: viewModel.isPersonalBestCelebration ? "sparkles" : "exclamationmark.triangle")
                        Text(pbMsg)
                            .font(.quicksand(15, bold: true))
                    }
                    .foregroundStyle(theme.baseTimerTextColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(theme.baseTimerTextColor.opacity(0.15)))
                    .transition(.scale.combined(with: .opacity))
                }

                Spacer(minLength: 8)

                // Inspection label
                if isInspecting {
                    Text("INSPECTION")
                        .font(.quicksand(15, bold: true))
                        .tracking(2.0)
                        .foregroundStyle(theme.baseTimerTextColor.opacity(0.85))
                }

                // Chronometer display
                chronometerDisplay(theme: theme)
                    .scaleEffect(viewModel.timerPhase == .running ? 1.12 : 1.0)
                    .animation(.easeOut(duration: settings.animationDuration), value: viewModel.timerPhase == .running)
                    .allowsHitTesting(false)

                // Quick actions bar (after a solve)
                if !isHiddenWhileRunning && (viewModel.showQuickActions || viewModel.showUndoPenalty) && viewModel.lastSolve != nil {
                    quickActionsBar(theme: theme)
                        .padding(.top, 4)
                        .transition(.opacity.combined(with: .scale))
                }

                // Cancel button while running/inspecting
                if isHiddenWhileRunning && settings.backCancelEnabled {
                    Button {
                        cancelSolve()
                    } label: {
                        Text("Cancel")
                            .font(.quicksand(13, bold: true))
                            .foregroundStyle(theme.baseTimerTextColor.opacity(0.65))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(theme.baseTimerTextColor.opacity(0.12)))
                    }
                    .padding(.top, 20)
                }

                Spacer(minLength: 8)

                // Bottom Stats + Scramble Preview
                if !isHiddenWhileRunning {
                    bottomInfoRow(theme: theme)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 10)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: settings.animationDuration), value: isHiddenWhileRunning)
        .onChange(of: viewModel.isPersonalBestCelebration) { _, isPB in
            if isPB {
                triggerRipple()
            }
        }
        .onDisappear {
            cancelTimers()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .alert("Edit Scramble", isPresented: $showEditScramble) {
            TextField("Scramble moves", text: $editScrambleText)
            Button("Done") {
                viewModel.setCustomScramble(editScrambleText)
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Add Comment", isPresented: $showCommentAlert) {
            TextField("Comment", text: $commentText)
            Button("Save") {
                viewModel.updateLastSolveComment(commentText)
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Delete Solve?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                viewModel.deleteLastSolve()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This solve will be permanently removed.")
        }
    }

    private var isInspecting: Bool {
        if case .inspecting = viewModel.timerPhase { return true }
        return false
    }

    // MARK: - Subviews

    private func scrambleCard(theme: AppTheme) -> some View {
        let fontSize = 16.0 * (CGFloat(settings.scrambleTextSizePercent) / 100.0)
        let hasBG = settings.showScrambleBackground
        let fgColor = hasBG ? theme.cardTextColor : theme.baseTimerTextColor

        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                if viewModel.isGeneratingScramble {
                    ProgressView()
                        .tint(fgColor)
                        .frame(maxWidth: .infinity, minHeight: 36)
                } else {
                    Text(viewModel.currentScramble)
                        .font(.quicksand(fontSize, bold: false))
                        .foregroundStyle(fgColor)
                        .multilineTextAlignment(.center)
                        .lineLimit(5)
                        .minimumScaleFactor(0.65)
                        .frame(maxWidth: .infinity)
                        .onTapGesture {
                            if !viewModel.trainerNeedsSelection && !viewModel.currentScramble.isEmpty {
                                viewModel.activeSheet = .scrambleZoom
                            }
                        }
                }
            }

            HStack(spacing: 20) {
                if settings.showScrambleHints && !viewModel.isTrainerMode && viewModel.currentPuzzle == .threeByThree && settings.scrambleEnabled {
                    scrambleToolButton(icon: "lightbulb", color: fgColor, disabled: !viewModel.canShowHint) {
                        viewModel.computeHintsIfNeeded()
                        viewModel.activeSheet = .scrambleHints
                    }
                }
                if !viewModel.isTrainerMode {
                    scrambleToolButton(icon: "pencil", color: fgColor) {
                        editScrambleText = viewModel.currentScramble
                        showEditScramble = true
                    }
                }
                if settings.manualEntryEnabled {
                    scrambleToolButton(icon: "plus.circle", color: fgColor) {
                        viewModel.activeSheet = .addTime
                    }
                }
                scrambleToolButton(icon: "arrow.clockwise", color: fgColor) {
                    viewModel.generateNewScramble()
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(hasBG ? theme.cardBgColor.opacity(0.95) : .clear)
                .shadow(color: .black.opacity(hasBG ? 0.12 : 0), radius: 5, y: 2)
        )
    }

    private func scrambleToolButton(icon: String, color: Color, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(color.opacity(disabled ? 0.35 : 0.85))
                .frame(width: 34, height: 28)
        }
        .disabled(disabled)
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func chronometerDisplay(theme: AppTheme) -> some View {
        switch viewModel.timerPhase {
        case .holding:
            let parts = TimeFormatter.splitComponents(0, showCentiseconds: settings.showCentiseconds)
            timeTextRow(main: parts.main, fraction: parts.fraction, suffix: nil)
        case .ready:
            let parts = TimeFormatter.splitComponents(0, showCentiseconds: settings.showCentiseconds)
            timeTextRow(main: parts.main, fraction: parts.fraction, suffix: nil)
        case .inspecting(let secs, let isPlusTwo):
            Text(isPlusTwo ? "+2" : "\(secs)")
                .font(.quicksand(baseTimerFontSize * 1.1, bold: true))
                .monospacedDigit()
                .foregroundStyle(isPlusTwo ? Color.orange : timerTextColor)
        case .running:
            if settings.hideTimeWhileRunning {
                Text("SOLVING")
                    .font(.quicksand(26, bold: true))
                    .tracking(2)
                    .foregroundStyle(timerTextColor.opacity(0.75))
            } else {
                TimelineView(.animation) { _ in
                    let elapsedMs = max(0, Int64((CACurrentMediaTime() - runStartTime) * 1000.0))
                    let parts = TimeFormatter.splitComponents(elapsedMs, showCentiseconds: settings.showCentiseconds)
                    timeTextRow(main: parts.main, fraction: parts.fraction, suffix: nil)
                }
            }
        case .idle:
            if viewModel.displayedPenalty == .dnf {
                Text("DNF")
                    .font(.quicksand(baseTimerFontSize, bold: true))
                    .foregroundStyle(timerTextColor)
            } else {
                let parts = TimeFormatter.splitComponents(viewModel.displayedTimeMillis, showCentiseconds: settings.showCentiseconds)
                let suffix = viewModel.displayedPenalty == .plusTwo ? "+" : nil
                timeTextRow(main: parts.main, fraction: parts.fraction, suffix: suffix)
            }
        }
    }

    private func timeTextRow(main: String, fraction: String?, suffix: String?) -> some View {
        HStack(alignment: .lastTextBaseline, spacing: 0) {
            Text(main)
                .font(.quicksand(baseTimerFontSize, bold: true))
                .monospacedDigit()
            if let fraction {
                Text(fraction)
                    .font(.quicksand(baseTimerFontSize * 0.62, bold: true))
                    .monospacedDigit()
            }
            if let suffix {
                Text(suffix)
                    .font(.quicksand(baseTimerFontSize * 0.55, bold: true))
                    .padding(.leading, 2)
            }
        }
        .foregroundStyle(timerTextColor)
        .lineLimit(1)
        .minimumScaleFactor(0.45)
        .padding(.horizontal, 16)
    }

    private func quickActionsBar(theme: AppTheme) -> some View {
        HStack(spacing: 18) {
            if viewModel.showUndoPenalty {
                Button {
                    viewModel.applyQuickPenalty(.none)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                        Text("Undo")
                    }
                    .font(.quicksand(14, bold: true))
                    .foregroundStyle(theme.baseTimerTextColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(theme.baseTimerTextColor.opacity(0.16)))
                }
            } else {
                qaButton(icon: "xmark", label: "Delete", theme: theme) {
                    showDeleteConfirm = true
                }
                qaButton(text: "DNF", theme: theme) {
                    viewModel.applyQuickPenalty(.dnf)
                }
                qaButton(text: "+2", theme: theme) {
                    viewModel.applyQuickPenalty(.plusTwo)
                }
                qaButton(icon: "text.bubble", label: "Comment", theme: theme) {
                    commentText = viewModel.lastSolve?.comment ?? ""
                    showCommentAlert = true
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func qaButton(icon: String? = nil, text: String? = nil, label: String = "", theme: AppTheme, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .bold))
                } else if let text {
                    Text(text)
                        .font(.quicksand(15, bold: true))
                }
            }
            .foregroundStyle(theme.baseTimerTextColor.opacity(0.9))
            .frame(minWidth: 44, minHeight: 38)
            .padding(.horizontal, 6)
            .background(Capsule().fill(theme.baseTimerTextColor.opacity(0.14)))
        }
        .accessibilityLabel(text ?? label)
        .buttonStyle(.plain)
    }

    private func bottomInfoRow(theme: AppTheme) -> some View {
        HStack(alignment: .bottom, spacing: 12) {
            if settings.showSessionStats {
                VStack(alignment: .leading, spacing: 2) {
                    if viewModel.showAverageRecordBadge {
                        Text("NEW RECORD")
                            .font(.quicksand(10, bold: true))
                            .foregroundStyle(theme.baseTimerTextColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(theme.baseTimerTextColor, lineWidth: 1)
                            )
                            .padding(.bottom, 2)
                    }
                    statLine(n: 5, theme: theme)
                    statLine(n: 12, theme: theme)
                    statLine(n: 50, theme: theme)
                    statLine(n: 100, theme: theme)
                }
                .foregroundStyle(theme.baseTimerTextColor.opacity(0.9))
                .allowsHitTesting(false)
            }

            Spacer(minLength: 8)

            // Scramble preview image
            if settings.showScrambleImage, let visual = viewModel.scrambleVisualState {
                let scale = settings.advancedTimerSettingsEnabled ? CGFloat(settings.scrambleImageSizePercent) / 100.0 : 1.0
                let w = min(145 * scale, UIScreen.main.bounds.width * 0.44)
                let h = w / CGFloat((viewModel.isTrainerMode ? .threeByThree : viewModel.currentPuzzle).previewAspectRatio)
                ScramblePreviewView(visualState: visual, colorScheme: settings.colorScheme)
                    .frame(width: w, height: h)
                    .onTapGesture {
                        viewModel.activeSheet = .scrambleZoom
                    }
            } else if settings.showSessionStats {
                otherSessionStats(theme: theme)
                    .allowsHitTesting(false)
            }
        }
    }

    private func statLine(n: Int, theme: AppTheme) -> some View {
        let stats = viewModel.statistics
        let currentRaw = stats.averageOf(n, isForCurrentSessionOnly: true)?.currentAverage ?? AverageCalculator.unknown
        let bestRaw = stats.averageOf(n, isForCurrentSessionOnly: false)?.bestAverage ?? AverageCalculator.unknown
        let current = AverageCalculator.translate(currentRaw)
        let best = AverageCalculator.translate(bestRaw)
        let isRecord = settings.showAverageRecordEnabled && viewModel.hasStoppedTimerOnce && current > 0 && best > 0 && current <= best
        let value = TimeFormatter.convertTimeToString(current)
        return Text("Ao\(n): \(value)")
            .font(.quicksand(12.5, bold: isRecord))
            .underline(isRecord)
            .monospacedDigit()
    }

    private func otherSessionStats(theme: AppTheme) -> some View {
        let s = viewModel.statistics
        return VStack(alignment: .trailing, spacing: 2) {
            Text("Dev: \(TimeFormatter.convertTimeToString(AverageCalculator.translate(s.sessionStdDeviation)))")
            Text("Mean: \(TimeFormatter.convertTimeToString(AverageCalculator.translate(s.sessionMeanTime)))")
            Text("Best: \(TimeFormatter.convertTimeToString(AverageCalculator.translate(s.sessionBestTime)))")
            Text("Count: \(s.sessionNumSolves)")
        }
        .font(.quicksand(12.5))
        .monospacedDigit()
        .foregroundStyle(theme.baseTimerTextColor.opacity(0.9))
    }

    // MARK: - Touch State Machine

    private func handleTouchDown() {
        if holdingDNF {
            return
        }

        switch viewModel.timerPhase {
        case .running:
            let elapsed = CACurrentMediaTime() - runStartTime
            guard elapsed >= 0.08 else { return } // 80ms accidental-stop guard
            stopSolve(elapsedMs: Int(elapsed * 1000.0))

        case .inspecting:
            if settings.holdToStartEnabled {
                holdCancelled = false
                startHoldTimer()
            } else if settings.startCueEnabled {
                isHighlighted = true
            }

        case .idle:
            if viewModel.isGeneratingScramble && settings.scrambleEnabled && !viewModel.isTrainerMode {
                return
            }
            if settings.inspectionEnabled {
                return
            }
            if settings.holdToStartEnabled {
                holdCancelled = false
                viewModel.timerPhase = .holding
                startHoldTimer()
            } else {
                viewModel.timerPhase = .ready
                if settings.startCueEnabled {
                    isHighlighted = true
                }
            }

        case .holding, .ready:
            break
        }
    }

    private func handleTouchUp() {
        if holdingDNF {
            holdingDNF = false
            return
        }

        switch viewModel.timerPhase {
        case .holding:
            holdCancelled = true
            holdTask?.cancel()
            viewModel.timerPhase = .idle
            isHighlighted = false

        case .ready:
            holdTask?.cancel()
            startSolve()

        case .inspecting(_, let isPlusTwo):
            if settings.holdToStartEnabled {
                if isHighlighted {
                    stopInspection()
                    startSolve(withPenalty: isPlusTwo ? .plusTwo : .none)
                } else {
                    holdCancelled = true
                    holdTask?.cancel()
                }
            } else {
                stopInspection()
                startSolve(withPenalty: isPlusTwo ? .plusTwo : .none)
            }

        case .idle:
            if settings.inspectionEnabled && !(viewModel.isGeneratingScramble && settings.scrambleEnabled && !viewModel.isTrainerMode) {
                startInspection()
            }

        case .running:
            break
        }
    }

    private func handleTouchCancelled() {
        holdCancelled = true
        holdTask?.cancel()
        isHighlighted = false
        if viewModel.timerPhase == .holding || viewModel.timerPhase == .ready {
            viewModel.timerPhase = .idle
        }
    }

    private func startHoldTimer() {
        holdTask?.cancel()
        holdTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, !holdCancelled else { return }
            isHighlighted = true
            InspectionFeedback.triggerReadyCue()
            if !isInspecting {
                viewModel.timerPhase = .ready
            }
        }
    }

    private func startInspection() {
        cancelTimers()
        let total = settings.inspectionTime
        inspectionStartTime = CACurrentMediaTime()
        didFireFirstWarning = false
        didFireSecondWarning = false
        viewModel.pbMessage = nil
        viewModel.showQuickActions = false
        viewModel.showUndoPenalty = false
        viewModel.timerPhase = .inspecting(secondsRemaining: total, isPlusTwo: false)
        UIApplication.shared.isIdleTimerDisabled = true

        let warn1 = total == 15 ? 8 : Int(Double(total) * 0.5)
        let warn2 = total == 15 ? 12 : Int(Double(total) * 0.8)

        inspectionTask = Task { @MainActor in
            while !Task.isCancelled {
                let elapsed = CACurrentMediaTime() - inspectionStartTime
                if settings.inspectionAlertEnabled {
                    if !didFireFirstWarning && elapsed >= Double(warn1) {
                        didFireFirstWarning = true
                        InspectionFeedback.trigger(alertType: settings.inspectionAlertType, strong: false)
                    }
                    if !didFireSecondWarning && elapsed >= Double(warn2) {
                        didFireSecondWarning = true
                        InspectionFeedback.trigger(alertType: settings.inspectionAlertType, strong: true)
                    }
                }
                if elapsed >= Double(total + 2) {
                    // Auto DNF after +2 window
                    holdingDNF = true
                    stopInspection()
                    viewModel.timerPhase = .idle
                    UIApplication.shared.isIdleTimerDisabled = false
                    viewModel.recordSolve(elapsedMillis: 0, penalty: .dnf, scramble: viewModel.currentScramble)
                    if settings.scrambleEnabled || viewModel.isTrainerMode {
                        viewModel.generateNewScramble()
                    }
                    return
                } else if elapsed >= Double(total) {
                    viewModel.timerPhase = .inspecting(secondsRemaining: 0, isPlusTwo: true)
                } else {
                    let rem = max(1, total - Int(elapsed))
                    viewModel.timerPhase = .inspecting(secondsRemaining: rem, isPlusTwo: false)
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    private func stopInspection() {
        inspectionTask?.cancel()
        inspectionTask = nil
    }

    private func startSolve(withPenalty penalty: Penalty = .none) {
        pendingInspectionPenalty = penalty
        solveScramble = viewModel.currentScramble
        isHighlighted = false
        viewModel.pbMessage = nil
        viewModel.isPersonalBestCelebration = false
        viewModel.isPersonalWorstAlert = false
        viewModel.showQuickActions = false
        viewModel.showUndoPenalty = false
        runStartTime = CACurrentMediaTime()
        viewModel.timerPhase = .running
        UIApplication.shared.isIdleTimerDisabled = true

        if settings.scrambleEnabled || viewModel.isTrainerMode {
            viewModel.generateNewScramble()
        }
    }

    private func stopSolve(elapsedMs: Int) {
        viewModel.timerPhase = .idle
        UIApplication.shared.isIdleTimerDisabled = false
        let pen = pendingInspectionPenalty
        pendingInspectionPenalty = .none
        viewModel.recordSolve(elapsedMillis: elapsedMs, penalty: pen, scramble: solveScramble)
    }

    private func cancelSolve() {
        cancelTimers()
        isHighlighted = false
        pendingInspectionPenalty = .none
        viewModel.timerPhase = .idle
        UIApplication.shared.isIdleTimerDisabled = false
        viewModel.displayedTimeMillis = 0
        viewModel.displayedPenalty = .none
        viewModel.showQuickActions = false
        viewModel.showUndoPenalty = false
    }

    private func cancelTimers() {
        holdTask?.cancel()
        inspectionTask?.cancel()
        holdTask = nil
        inspectionTask = nil
    }

    private func triggerRipple() {
        rippleScale = 0.4
        rippleOpacity = 0.7
        withAnimation(.easeOut(duration: 1.6)) {
            rippleScale = 2.6
            rippleOpacity = 0.0
        }
    }
}
