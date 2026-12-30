import SwiftUI
import TwistyTimerCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            Form {
                Section("Inspection") {
                    Toggle("WCA Inspection", isOn: $settings.inspectionEnabled)
                    if settings.inspectionEnabled {
                        Stepper("Inspection time: \(settings.inspectionTime)s", value: $settings.inspectionTime, in: 5...60)
                        Toggle("Inspection alerts (8s / 12s)", isOn: $settings.inspectionAlertEnabled)
                        if settings.inspectionAlertEnabled {
                            Picker("Alert type", selection: $settings.inspectionAlertType) {
                                Text("Vibration").tag("vibration")
                                Text("Sound").tag("sound")
                                Text("Both").tag("both")
                            }
                        }
                    }
                }

                Section("Timer Behavior") {
                    Toggle("Manual time entry button", isOn: $settings.manualEntryEnabled)
                    Toggle("Start cue highlight", isOn: $settings.startCueEnabled)
                    Toggle("Hold 0.5s to start", isOn: $settings.holdToStartEnabled)
                    Toggle("Show cancel button while solving", isOn: $settings.backCancelEnabled)
                    Toggle("Show PB alert & ripple", isOn: $settings.showBestTimeAlert)
                    Toggle("Highlight average records", isOn: $settings.showAverageRecordEnabled)
                    Toggle("Show personal worst alert", isOn: $settings.showWorstTimeAlert)
                    Stepper("Animation duration: \(settings.animationDurationMs)ms", value: $settings.animationDurationMs, in: 0...600, step: 50)
                }

                Section("Scramble & Hints") {
                    Toggle("Generate scrambles", isOn: $settings.scrambleEnabled)
                        .onChange(of: settings.scrambleEnabled) { _, enabled in
                            if enabled { viewModel.generateNewScramble() }
                        }
                    if settings.scrambleEnabled {
                        Toggle("Show 3x3 cross hints button", isOn: $settings.showScrambleHints)
                        if settings.showScrambleHints {
                            Toggle("Include X-Cross hints", isOn: $settings.showScrambleXCrossHints)
                            NavigationLink("Cross Hint Faces") {
                                CrossHintFacesView(settings: settings)
                            }
                        }
                    }
                }

                Section("Appearance") {
                    Toggle("Show scramble image", isOn: $settings.showScrambleImage)
                    Toggle("Show session stats", isOn: $settings.showSessionStats)
                    Toggle("Show quick action buttons", isOn: $settings.showQuickActions)
                    Toggle("Hide time while running", isOn: $settings.hideTimeWhileRunning)
                    Toggle("Scramble box background", isOn: $settings.showScrambleBackground)
                    Toggle("Show centiseconds", isOn: $settings.showCentiseconds)
                    Stepper("Scramble text size: \(settings.scrambleTextSizePercent)%", value: $settings.scrambleTextSizePercent, in: 60...180, step: 10)
                }

                Section("Advanced Sizing") {
                    Toggle("Enable advanced sizing", isOn: $settings.advancedTimerSettingsEnabled)
                    if settings.advancedTimerSettingsEnabled {
                        Stepper("Timer text size: \(settings.timerTextSizePercent)%", value: $settings.timerTextSizePercent, in: 50...180, step: 10)
                        Stepper("Scramble image size: \(settings.scrambleImageSizePercent)%", value: $settings.scrambleImageSizePercent, in: 50...180, step: 10)
                    }
                }

                Section("General & Statistics") {
                    Toggle("Swipe between tabs", isOn: $settings.tabSwipingEnabled)
                    Toggle("Transparent top bar", isOn: $settings.transparentHeaderBackground)
                    Toggle("Show clear session button", isOn: $settings.showClearButton)
                    Stepper("Large average trim: \(settings.statTrimSizePercent)%", value: $settings.statTrimSizePercent, in: 0...40)
                        .onChange(of: settings.statTrimSizePercent) { _, _ in
                            viewModel.reloadStatistics()
                            viewModel.reloadChart()
                        }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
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
