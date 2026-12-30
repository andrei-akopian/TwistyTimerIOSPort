import SwiftUI
import TwistyTimerCore

struct ColorSchemeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var settings: AppSettings
    @State private var showResetConfirm = false

    var body: some View {
        let previewState = PuzzleVisualState.simulate(puzzle: .threeByThree, scramble: "R U R' U' F R F' L' U2 L")

        NavigationStack {
            Form {
                Section {
                    ScramblePreviewView(visualState: previewState, colorScheme: settings.colorScheme)
                        .aspectRatio(4.0 / 3.0, contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: 160)
                        .padding(.vertical, 8)
                } header: {
                    Text("Live Preview")
                }

                Section("Face Colors") {
                    colorRow("Top (U)", hex: Binding(
                        get: { settings.colorScheme.top },
                        set: { settings.colorScheme.top = $0 }
                    ))
                    colorRow("Down (D)", hex: Binding(
                        get: { settings.colorScheme.down },
                        set: { settings.colorScheme.down = $0 }
                    ))
                    colorRow("Front (F)", hex: Binding(
                        get: { settings.colorScheme.front },
                        set: { settings.colorScheme.front = $0 }
                    ))
                    colorRow("Back (B)", hex: Binding(
                        get: { settings.colorScheme.back },
                        set: { settings.colorScheme.back = $0 }
                    ))
                    colorRow("Left (L)", hex: Binding(
                        get: { settings.colorScheme.left },
                        set: { settings.colorScheme.left = $0 }
                    ))
                    colorRow("Right (R)", hex: Binding(
                        get: { settings.colorScheme.right },
                        set: { settings.colorScheme.right = $0 }
                    ))
                }

                Section {
                    Button("Reset to Default Colors", role: .destructive) {
                        showResetConfirm = true
                    }
                }
            }
            .navigationTitle("Cube Color Scheme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Reset Color Scheme?", isPresented: $showResetConfirm) {
                Button("Reset", role: .destructive) {
                    settings.resetColorScheme()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func colorRow(_ title: String, hex: Binding<String>) -> some View {
        let binding = Binding<Color>(
            get: { Color(hex: hex.wrappedValue) },
            set: { hex.wrappedValue = $0.toHex6 }
        )
        return ColorPicker(title, selection: binding, supportsOpacity: false)
    }
}
