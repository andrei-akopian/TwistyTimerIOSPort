import SwiftUI
import TwistyTimerCore

struct AddTimeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var rawDigits = ""
    @State private var useCurrentScramble = true
    @State private var penalty: Penalty = .none
    @State private var comment = ""
    @FocusState private var isFocused: Bool

    private var formattedTime: String {
        TimeFormatter.formatManualEntryDigits(rawDigits)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Time") {
                    TextField("e.g. 1234 → 12.34", text: $rawDigits)
                        .keyboardType(.numberPad)
                        .font(.quicksand(26, bold: true))
                        .focused($isFocused)
                        .onChange(of: rawDigits) { _, newValue in
                            let digitsOnly = String(newValue.filter { $0.isNumber }.prefix(8))
                            if digitsOnly != newValue {
                                rawDigits = digitsOnly
                            }
                        }

                    if !formattedTime.isEmpty {
                        HStack {
                            Text("Parsed time")
                            Spacer()
                            Text(formattedTime)
                                .font(.quicksand(18, bold: true))
                                .monospacedDigit()
                        }
                    }
                }

                Section("Options") {
                    Picker("Penalty", selection: $penalty) {
                        Text("OK").tag(Penalty.none)
                        Text("+2").tag(Penalty.plusTwo)
                        Text("DNF").tag(Penalty.dnf)
                    }
                    .pickerStyle(.segmented)

                    Toggle("Attach current scramble", isOn: $useCurrentScramble)

                    TextField("Comment (optional)", text: $comment)
                }
            }
            .navigationTitle("Add Solve Time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let ms = TimeFormatter.parseAddedTime(formattedTime)
                        if ms > 0 || penalty == .dnf {
                            viewModel.addManualSolve(
                                timeMillis: ms,
                                penalty: penalty,
                                comment: comment,
                                useCurrentScramble: useCurrentScramble
                            )
                        }
                        dismiss()
                    }
                    .disabled(formattedTime.isEmpty && penalty != .dnf)
                }
            }
            .onAppear {
                isFocused = true
            }
        }
    }
}
