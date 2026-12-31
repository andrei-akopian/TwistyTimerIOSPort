import SwiftUI
import TwistyTimerCore
import UIKit

struct TimerView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var rippleScale: CGFloat = 0.6
    @State private var rippleOpacity: Double = 0
    @State private var showEditScramble: Bool = false
    @State private var editScrambleText: String = ""
    @State private var showCommentAlert: Bool = false
    @State private var commentText: String = ""
    @State private var showDeleteConfirm: Bool = false
    @State private var availableWidth: CGFloat = 390

    private var timerDisplayColor: Color {
        switch viewModel.timerPhase {
        case .holding:
            return .orange
        case .ready:
            return .green
        case .inspecting(_, let isPlusTwo, let warningLevel):
            if isPlusTwo { return .orange }
            if warningLevel >= 2 { return .red }
            if warningLevel == 1 { return .orange }
            return settings.activeTheme.timerTextColor(style: settings.activeTextStyle)
        default:
            if viewModel.isTimerHighlighted {
                return .green
            }
            return settings.activeTheme.timerTextColor(style: settings.activeTextStyle)
        }
    }

    private var baseTimerFontSize: CGFloat {
        let scale = settings.advancedTimerSettingsEnabled ? CGFloat(settings.timerTextSizePercent) / 100.0 : 1.0
        return 76 * scale
    }

    var body: some View {
        let theme = settings.activeTheme
        let hideChrome = viewModel.timerPhase.isChromeHidden

        ZStack {
            ThemeBackgroundView(theme: theme)

            // PB ripple animation
            Circle()
                .stroke(theme.accentColor.opacity(rippleOpacity), lineWidth: 4)
                .scaleEffect(rippleScale)
                .allowsHitTesting(false)

            // Full-area touch surface for starting/stopping
            TimerTouchView(
                onTouchDown: viewModel.handleTimerTouchDown,
                onTouchUp: viewModel.handleTimerTouchUp,
                onTouchCancelled: viewModel.handleTimerTouchCancelled
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                // Scramble Card
                if (settings.scrambleEnabled || viewModel.isTrainerMode) && !hideChrome {
                    scrambleSection(theme: theme)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // PB / PW Banner
                if let pbMsg = viewModel.pbMessage, !hideChrome {
                    Label(pbMsg, systemImage: viewModel.isPersonalBestCelebration ? "sparkles" : "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.isSystemAdaptive ? Color.primary : theme.baseTimerTextColor)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                        .transition(.scale.combined(with: .opacity))
                }

                Spacer(minLength: 12)

                // Phase status caption
                phaseCaption(theme: theme)

                // Chronometer readout
                chronometerDisplay(theme: theme)
                    .scaleEffect(viewModel.timerPhase.isRunning ? 1.12 : 1.0)
                    .animation(.easeOut(duration: settings.animationDuration), value: viewModel.timerPhase.isRunning)
                    .allowsHitTesting(false)

                // Post-solve quick actions
                if !hideChrome && (viewModel.showQuickActions || viewModel.showUndoPenalty) && viewModel.lastSolve != nil {
                    quickActionsBar(theme: theme)
                        .padding(.top, 4)
                        .transition(.opacity.combined(with: .scale))
                }

                // Cancel button while inspecting/running
                if hideChrome && settings.backCancelEnabled {
                    Button {
                        viewModel.cancelActiveSolve()
                    } label: {
                        Label("Cancel", systemImage: "xmark")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.isSystemAdaptive ? Color.secondary : theme.baseTimerTextColor.opacity(0.8))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                    .padding(.top, 24)
                }

                Spacer(minLength: 12)

                // Bottom session summary & scramble preview
                if !hideChrome {
                    bottomInfoRow(theme: theme)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: settings.animationDuration), value: hideChrome)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.isSystemAdaptive ? .automatic : .hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    ForEach(viewModel.availableCategories, id: \.self) { category in
                        Button {
                            viewModel.selectCategory(category)
                        } label: {
                            HStack {
                                Text(category)
                                if category == viewModel.currentCategory {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                    Divider()
                    Button {
                        viewModel.activeSheet = .categoryPicker
                    } label: {
                        Label("Manage Categories…", systemImage: "tag")
                    }
                } label: {
                    Image(systemName: "tag")
                        .foregroundStyle(theme.isSystemAdaptive ? Color.accentColor : theme.baseTimerTextColor)
                }
                .accessibilityLabel("Categories")
            }

            ToolbarItem(placement: .principal) {
                Button {
                    viewModel.activeSheet = .puzzlePicker
                } label: {
                    HStack(spacing: 4) {
                        Text(viewModel.headerTitle)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Text("· \(viewModel.currentCategory)")
                            .font(.subheadline)
                            .foregroundStyle(theme.isSystemAdaptive ? Color.secondary : theme.baseTimerTextColor.opacity(0.75))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(theme.isSystemAdaptive ? Color.primary : theme.baseTimerTextColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(theme.isSystemAdaptive ? Color(.secondarySystemGroupedBackground).opacity(0.9) : theme.cardBgColor.opacity(0.28))
                    )
                }
                .buttonStyle(.plain)
            }

            if viewModel.isTrainerMode {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.activeSheet = .trainerPicker(viewModel.currentTrainerSubset)
                    } label: {
                        Image(systemName: "checklist")
                            .foregroundStyle(theme.isSystemAdaptive ? Color.accentColor : theme.baseTimerTextColor)
                    }
                    .accessibilityLabel("Select Trainer Cases")
                }
            }

            if settings.manualEntryEnabled {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.activeSheet = .addTime
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(theme.isSystemAdaptive ? Color.accentColor : theme.baseTimerTextColor)
                    }
                    .accessibilityLabel("Add Solve Time")
                }
            }
        }
        .statusBarHidden(viewModel.timerPhase.isRunning)
        .onChange(of: viewModel.isPersonalBestCelebration) { _, isPB in
            if isPB { triggerRipple() }
        }
        .onDisappear {
            if !viewModel.timerPhase.isRunning && !viewModel.timerPhase.isInspecting {
                viewModel.cancelTimerTasks()
                UIApplication.shared.isIdleTimerDisabled = false
            }
        }
        .alert("Edit Scramble", isPresented: $showEditScramble) {
            TextField("Scramble moves", text: $editScrambleText)
            Button("Done") { viewModel.setCustomScramble(editScrambleText) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Add Comment", isPresented: $showCommentAlert) {
            TextField("Comment", text: $commentText)
            Button("Save") { viewModel.updateLastSolveComment(commentText) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Delete Solve?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { viewModel.deleteLastSolve() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This solve will be permanently removed.")
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private func phaseCaption(theme: AppTheme) -> some View {
        switch viewModel.timerPhase {
        case .holding:
            Text("HOLD…")
                .font(.caption.weight(.bold))
                .tracking(1.6)
                .foregroundStyle(.orange)
        case .ready:
            Text("RELEASE TO START")
                .font(.caption.weight(.bold))
                .tracking(1.6)
                .foregroundStyle(.green)
        case .inspecting(_, let isPlusTwo, _):
            Text(isPlusTwo ? "INSPECTION · +2" : "INSPECTION")
                .font(.caption.weight(.bold))
                .tracking(1.8)
                .foregroundStyle(isPlusTwo ? .orange : theme.secondaryTimerTextColor)
        default:
            EmptyView()
        }
    }

    private func adaptiveScrambleBaseFontSize() -> CGFloat {
        if viewModel.isTrainerMode { return 16.0 }
        switch viewModel.currentPuzzle {
        case .sixBySix, .sevenBySeven, .megaminx:
            return 12.5
        case .fourByFour, .fiveByFive:
            return 14.0
        default:
            return 16.0
        }
    }

    private func scrambleSection(theme: AppTheme) -> some View {
        let baseFont = adaptiveScrambleBaseFontSize()
        let fontSize = baseFont * (CGFloat(settings.scrambleTextSizePercent) / 100.0)
        let hasCard = settings.showScrambleBackground || theme.isSystemAdaptive
        let fgColor = theme.isSystemAdaptive ? Color.primary : (settings.showScrambleBackground ? theme.cardTextColor : theme.baseTimerTextColor)
        let isLongScramble = !viewModel.isTrainerMode && (viewModel.currentPuzzle == .megaminx || viewModel.currentPuzzle == .sixBySix || viewModel.currentPuzzle == .sevenBySeven || settings.scrambleTextSizePercent > 130)

        return VStack(spacing: 10) {
            if viewModel.isGeneratingScramble {
                ProgressView()
                    .tint(fgColor)
                    .frame(maxWidth: .infinity, minHeight: 38)
            } else if isLongScramble {
                let scrambleText = Text(viewModel.currentScramble)
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundStyle(fgColor)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if viewModel.trainerNeedsSelection {
                            viewModel.activeSheet = .trainerPicker(viewModel.currentTrainerSubset)
                        } else if !viewModel.currentScramble.isEmpty {
                            viewModel.activeSheet = .scrambleZoom
                        }
                    }

                ViewThatFits(in: .vertical) {
                    scrambleText
                    ScrollView(.vertical, showsIndicators: false) {
                        scrambleText
                    }
                    .frame(maxHeight: 168)
                }
            } else {
                Text(viewModel.currentScramble)
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundStyle(fgColor)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if viewModel.trainerNeedsSelection {
                            viewModel.activeSheet = .trainerPicker(viewModel.currentTrainerSubset)
                        } else if !viewModel.currentScramble.isEmpty {
                            viewModel.activeSheet = .scrambleZoom
                        }
                    }
            }

            HStack(spacing: 18) {
                if viewModel.isTrainerMode {
                    Button {
                        viewModel.activeSheet = .trainerPicker(viewModel.currentTrainerSubset)
                    } label: {
                        Label("Cases", systemImage: "checklist")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(fgColor.opacity(0.85))
                } else {
                    if settings.showScrambleHints && viewModel.currentPuzzle == .threeByThree && settings.scrambleEnabled {
                        scrambleAction(icon: "lightbulb", label: "Cross Hints", color: fgColor, disabled: !viewModel.canShowHint) {
                            viewModel.computeHintsIfNeeded()
                            viewModel.activeSheet = .scrambleHints
                        }
                    }
                    scrambleAction(icon: "pencil", label: "Edit Scramble", color: fgColor) {
                        editScrambleText = viewModel.currentScramble
                        showEditScramble = true
                    }
                    scrambleAction(icon: "doc.on.doc", label: "Copy Scramble", color: fgColor, disabled: viewModel.currentScramble.isEmpty) {
                        UIPasteboard.general.string = viewModel.currentScramble
                        viewModel.showToast("Scramble copied")
                    }
                }
                scrambleAction(icon: "arrow.clockwise", label: "New Scramble", color: fgColor) {
                    viewModel.generateNewScramble()
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Group {
                if hasCard {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(theme.isSystemAdaptive ? Color(.secondarySystemGroupedBackground) : theme.cardBgColor.opacity(0.92))
                        .shadow(color: .black.opacity(theme.isSystemAdaptive ? 0.05 : 0.12), radius: 6, y: 2)
                }
            }
        )
    }

    private func scrambleAction(icon: String, label: String, color: Color, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(color.opacity(disabled ? 0.3 : 0.8))
                .frame(width: 34, height: 28)
        }
        .disabled(disabled)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func chronometerDisplay(theme: AppTheme) -> some View {
        switch viewModel.timerPhase {
        case .holding, .ready:
            let parts = TimeFormatter.splitComponents(0, showCentiseconds: settings.showCentiseconds)
            timeTextRow(main: parts.main, fraction: parts.fraction, suffix: nil)

        case .inspecting(let secs, let isPlusTwo, _):
            Text(isPlusTwo ? "+2" : "\(secs)")
                .font(.timerDisplay(baseTimerFontSize * 1.12))
                .foregroundStyle(timerDisplayColor)

        case .running:
            if settings.hideTimeWhileRunning {
                Text("SOLVING")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .tracking(2.5)
                    .foregroundStyle(timerDisplayColor.opacity(0.75))
            } else {
                TimelineView(.animation) { _ in
                    let elapsedMs = viewModel.currentRunElapsedMillis(at: CACurrentMediaTime())
                    let parts = TimeFormatter.splitComponents(elapsedMs, showCentiseconds: settings.showCentiseconds)
                    timeTextRow(main: parts.main, fraction: parts.fraction, suffix: nil)
                }
            }

        case .idle:
            if viewModel.displayedPenalty == .dnf {
                Text("DNF")
                    .font(.timerDisplay(baseTimerFontSize))
                    .foregroundStyle(timerDisplayColor)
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
                .font(.timerDisplay(baseTimerFontSize))
            if let fraction {
                Text(fraction)
                    .font(.timerDisplay(baseTimerFontSize * 0.6))
            }
            if let suffix {
                Text(suffix)
                    .font(.timerDisplay(baseTimerFontSize * 0.5))
                    .padding(.leading, 2)
            }
        }
        .foregroundStyle(timerDisplayColor)
        .lineLimit(1)
        .minimumScaleFactor(0.42)
        .padding(.horizontal, 16)
    }

    private func quickActionsBar(theme: AppTheme) -> some View {
        HStack(spacing: 10) {
            if viewModel.showUndoPenalty {
                Button {
                    viewModel.applyQuickPenalty(.none)
                } label: {
                    Label("Undo Penalty", systemImage: "arrow.uturn.backward")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.isSystemAdaptive ? Color.primary : theme.baseTimerTextColor)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                }
            } else {
                qaPill(icon: "trash", label: "Delete", tint: .red, theme: theme) {
                    showDeleteConfirm = true
                }
                qaPill(text: "+2", label: "Plus Two", tint: .orange, theme: theme) {
                    viewModel.applyQuickPenalty(.plusTwo)
                }
                qaPill(text: "DNF", label: "Did Not Finish", tint: .red, theme: theme) {
                    viewModel.applyQuickPenalty(.dnf)
                }
                qaPill(icon: "text.bubble", label: "Comment", tint: theme.isSystemAdaptive ? .accentColor : theme.baseTimerTextColor, theme: theme) {
                    commentText = viewModel.lastSolve?.comment ?? ""
                    showCommentAlert = true
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func qaPill(icon: String? = nil, text: String? = nil, label: String, tint: Color, theme: AppTheme, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                } else if let text {
                    Text(text)
                        .font(.subheadline.weight(.bold))
                }
            }
            .foregroundStyle(theme.isSystemAdaptive ? tint : theme.baseTimerTextColor)
            .frame(minWidth: 46, minHeight: 38)
            .padding(.horizontal, 6)
            .background(.ultraThinMaterial, in: Capsule())
        }
        .accessibilityLabel(label)
    }

    private func bottomInfoRow(theme: AppTheme) -> some View {
        let scale = settings.advancedTimerSettingsEnabled ? CGFloat(settings.scrambleImageSizePercent) / 100.0 : 1.0
        let puzzle = viewModel.isTrainerMode ? PuzzleType.threeByThree : viewModel.currentPuzzle
        let aspect = CGFloat(puzzle.previewAspectRatio)
        let maxW = min(164 * scale, max(120, availableWidth * 0.48))
        let maxH = min(116 * scale, 165)
        let fittedW = min(maxW, maxH * aspect)
        let fittedH = fittedW / aspect

        return HStack(alignment: .bottom, spacing: 12) {
            if settings.showSessionStats {
                VStack(alignment: .leading, spacing: 4) {
                    if viewModel.showAverageRecordBadge {
                        Text("NEW RECORD")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(theme.isSystemAdaptive ? Color.accentColor : theme.baseTimerTextColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .stroke(theme.isSystemAdaptive ? Color.accentColor : theme.baseTimerTextColor, lineWidth: 1)
                            )
                            .padding(.bottom, 2)
                    }
                    statLine(n: 5, theme: theme)
                    statLine(n: 12, theme: theme)
                    statLine(n: 50, theme: theme)
                    statLine(n: 100, theme: theme)
                }
                .foregroundStyle(theme.secondaryTimerTextColor)
                .allowsHitTesting(false)
            }

            Spacer(minLength: 8)

            if settings.showScrambleImage && (settings.scrambleEnabled || viewModel.isTrainerMode) {
                if let visual = viewModel.scrambleVisualState {
                    ScramblePreviewView(visualState: visual, colorScheme: settings.colorScheme)
                        .frame(width: fittedW, height: fittedH)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(theme.isSystemAdaptive ? Color(.secondarySystemGroupedBackground) : Color.clear)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.activeSheet = .scrambleZoom
                        }
                } else if viewModel.isGeneratingScramble {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(theme.isSystemAdaptive ? Color(.secondarySystemGroupedBackground).opacity(0.75) : Color.clear)
                        .frame(width: fittedW + 16, height: fittedH + 16)
                        .overlay {
                            ProgressView()
                                .tint(theme.isSystemAdaptive ? Color.secondary : theme.baseTimerTextColor)
                        }
                }
            } else if settings.showSessionStats {
                otherSessionStats(theme: theme)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, alignment: .bottom)
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { availableWidth = geo.size.width }
                    .onChange(of: geo.size.width) { _, w in availableWidth = w }
            }
        )
    }

    private func statLine(n: Int, theme: AppTheme) -> some View {
        let stats = viewModel.statistics
        let currentRaw = stats.averageOf(n, isForCurrentSessionOnly: true)?.currentAverage ?? AverageCalculator.unknown
        let bestRaw = stats.averageOf(n, isForCurrentSessionOnly: false)?.bestAverage ?? AverageCalculator.unknown
        let current = AverageCalculator.translate(currentRaw)
        let best = AverageCalculator.translate(bestRaw)
        let isRecord = settings.showAverageRecordEnabled && viewModel.hasStoppedTimerOnce && current > 0 && best > 0 && current <= best
        let value = TimeFormatter.convertTimeToString(current)
        return HStack(spacing: 6) {
            Text("Ao\(n)")
                .font(.caption.weight(.medium))
                .frame(width: 44, alignment: .leading)
            Text(value)
                .font(.caption.weight(isRecord ? .bold : .semibold).monospacedDigit())
                .foregroundStyle(isRecord ? (theme.isSystemAdaptive ? Color.accentColor : theme.baseTimerTextColor) : theme.secondaryTimerTextColor)
                .underline(isRecord)
        }
    }

    private func otherSessionStats(theme: AppTheme) -> some View {
        let s = viewModel.statistics
        return VStack(alignment: .trailing, spacing: 3) {
            Text("Dev \(TimeFormatter.convertTimeToString(AverageCalculator.translate(s.sessionStdDeviation)))")
            Text("Mean \(TimeFormatter.convertTimeToString(AverageCalculator.translate(s.sessionMeanTime)))")
            Text("Best \(TimeFormatter.convertTimeToString(AverageCalculator.translate(s.sessionBestTime)))")
            Text("Count \(s.sessionNumSolves)")
        }
        .font(.caption.weight(.medium).monospacedDigit())
        .foregroundStyle(theme.secondaryTimerTextColor)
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
