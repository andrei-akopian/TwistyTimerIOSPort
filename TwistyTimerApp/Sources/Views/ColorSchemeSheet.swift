import SwiftUI
import TwistyTimerCore

struct ColorSchemeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var settings: AppSettings
    @State private var showResetConfirm = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("Customize each face color used on scramble previews and algorithm diagrams.")
                    .font(.quicksand(13.5))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)

                // Interactive cube net layout (4x3)
                VStack(spacing: 12) {
                    HStack {
                        facePicker(title: "Top (U)", hex: Binding(
                            get: { settings.colorScheme.top },
                            set: { settings.colorScheme.top = $0 }
                        ))
                    }
                    HStack(spacing: 12) {
                        facePicker(title: "Left (L)", hex: Binding(
                            get: { settings.colorScheme.left },
                            set: { settings.colorScheme.left = $0 }
                        ))
                        facePicker(title: "Front (F)", hex: Binding(
                            get: { settings.colorScheme.front },
                            set: { settings.colorScheme.front = $0 }
                        ))
                        facePicker(title: "Right (R)", hex: Binding(
                            get: { settings.colorScheme.right },
                            set: { settings.colorScheme.right = $0 }
                        ))
                        facePicker(title: "Back (B)", hex: Binding(
                            get: { settings.colorScheme.back },
                            set: { settings.colorScheme.back = $0 }
                        ))
                    }
                    HStack {
                        facePicker(title: "Down (D)", hex: Binding(
                            get: { settings.colorScheme.down },
                            set: { settings.colorScheme.down = $0 }
                        ))
                    }
                }
                .padding()

                Button("Reset to Default Colors", role: .destructive) {
                    showResetConfirm = true
                }
                .font(.quicksand(14, bold: true))

                Spacer()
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

    private func facePicker(title: String, hex: Binding<String>) -> some View {
        let colorBinding = Binding<Color>(
            get: { Color(hex: hex.wrappedValue) },
            set: { hex.wrappedValue = $0.toHex6 }
        )
        return VStack(spacing: 6) {
            ColorPicker("", selection: colorBinding, supportsOpacity: false)
                .labelsHidden()
                .scaleEffect(1.4)
                .frame(width: 52, height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(hex: hex.wrappedValue))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.black.opacity(0.25), lineWidth: 1)
                        )
                )
            Text(title)
                .font(.quicksand(11, bold: true))
                .foregroundStyle(.secondary)
        }
        .frame(width: 72)
    }
}
