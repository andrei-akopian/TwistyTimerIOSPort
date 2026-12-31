import SwiftUI
import TwistyTimerCore

struct SettingsView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Section("Customization & Data") {
                Button {
                    viewModel.activeSheet = .themePicker
                } label: {
                    HStack {
                        Label {
                            Text("App Theme").foregroundStyle(.primary)
                        } icon: {
                            Image(systemName: "paintpalette").foregroundStyle(Color.accentColor)
                        }
                        Spacer()
                        Text(settings.activeTheme.name)
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.activeSheet = .colorScheme
                } label: {
                    HStack {
                        Label {
                            Text("Cube Color Scheme").foregroundStyle(.primary)
                        } icon: {
                            Image(systemName: "swatchpalette").foregroundStyle(Color.accentColor)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.activeSheet = .exportImport
                } label: {
                    HStack {
                        Label {
                            Text("Export / Import Solves").foregroundStyle(.primary)
                        } icon: {
                            Image(systemName: "arrow.up.arrow.down.circle").foregroundStyle(Color.accentColor)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)
            }

            Section("Inspection") {
                Toggle("WCA Inspection", isOn: $settings.inspectionEnabled)
                if settings.inspectionEnabled {
                    Stepper("Duration: \(settings.inspectionTime)s", value: $settings.inspectionTime, in: 5...60)
                    Toggle("Inspection Alerts (8s / 12s)", isOn: $settings.inspectionAlertEnabled)
                    if settings.inspectionAlertEnabled {
                        Picker("Alert Type", selection: $settings.inspectionAlertType) {
                            Text("Vibration").tag("vibration")
                            Text("Sound").tag("sound")
                            Text("Both").tag("both")
                        }
                    }
                }
            }

            Section("Timer Behavior") {
                Toggle("Manual Time Entry", isOn: $settings.manualEntryEnabled)
                Toggle("Start Cue Highlight", isOn: $settings.startCueEnabled)
                Toggle("Hold 0.5s to Start", isOn: $settings.holdToStartEnabled)
                Toggle("Show Cancel Button", isOn: $settings.backCancelEnabled)
                Toggle("Personal Best Alert & Ripple", isOn: $settings.showBestTimeAlert)
                Toggle("Highlight Average Records", isOn: $settings.showAverageRecordEnabled)
                Toggle("Personal Worst Alert", isOn: $settings.showWorstTimeAlert)
                Stepper("Animation: \(settings.animationDurationMs)ms", value: $settings.animationDurationMs, in: 0...600, step: 50)
            }

            Section("Scramble & Hints") {
                Toggle("Generate Scrambles", isOn: $settings.scrambleEnabled)
                    .onChange(of: settings.scrambleEnabled) { _, enabled in
                        if enabled { viewModel.generateNewScramble() }
                    }
                if settings.scrambleEnabled {
                    Toggle("3×3 Cross Hints", isOn: $settings.showScrambleHints)
                    if settings.showScrambleHints {
                        Toggle("Include X-Cross Hints", isOn: $settings.showScrambleXCrossHints)
                        NavigationLink("Cross Hint Faces") {
                            CrossHintFacesView(settings: settings)
                        }
                    }
                }
            }

            Section("Appearance") {
                Toggle("Show Scramble Preview", isOn: $settings.showScrambleImage)
                Toggle("Show Session Stats", isOn: $settings.showSessionStats)
                Toggle("Show Quick Actions", isOn: $settings.showQuickActions)
                Toggle("Hide Time While Running", isOn: $settings.hideTimeWhileRunning)
                Toggle("Scramble Card Background", isOn: $settings.showScrambleBackground)
                Toggle("Show Centiseconds", isOn: $settings.showCentiseconds)
                Stepper("Scramble Text Size: \(settings.scrambleTextSizePercent)%", value: $settings.scrambleTextSizePercent, in: 60...180, step: 10)
            }

            Section("Advanced Sizing") {
                Toggle("Custom Sizes", isOn: $settings.advancedTimerSettingsEnabled)
                if settings.advancedTimerSettingsEnabled {
                    Stepper("Timer Size: \(settings.timerTextSizePercent)%", value: $settings.timerTextSizePercent, in: 50...180, step: 10)
                    Stepper("Preview Size: \(settings.scrambleImageSizePercent)%", value: $settings.scrambleImageSizePercent, in: 50...180, step: 10)
                }
            }

            Section("Statistics & List") {
                Toggle("Show Clear Session Button", isOn: $settings.showClearButton)
                Stepper("Large Average Trim: \(settings.statTrimSizePercent)%", value: $settings.statTrimSizePercent, in: 0...40)
                    .onChange(of: settings.statTrimSizePercent) { _, _ in
                        viewModel.reloadStatistics()
                        viewModel.reloadChart()
                    }
            }

            Section {
                NavigationLink {
                    AboutView()
                } label: {
                    Label("About (Unofficial Port)", systemImage: "info.circle")
                }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct CrossHintFacesView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        List {
            ForEach(CubeFace.allCases) { face in
                Toggle(face.displayName, isOn: Binding(
                    get: { settings.crossHintFaces.contains(face) },
                    set: { enabled in
                        if enabled {
                            settings.crossHintFaces.insert(face)
                        } else {
                            settings.crossHintFaces.remove(face)
                        }
                    }
                ))
            }
        }
        .navigationTitle("Cross Hint Faces")
    }
}
