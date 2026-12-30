import SwiftUI
import TwistyTimerCore

struct PuzzlePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            List {
                Section("WCA Puzzles") {
                    ForEach(PuzzleType.allCases) { puzzle in
                        let selected = !viewModel.isTrainerMode && puzzle == viewModel.currentPuzzle
                        Button {
                            viewModel.selectPuzzle(puzzle)
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: puzzle.sfSymbolName)
                                    .font(.body)
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 26)
                                Text(puzzle.displayName)
                                    .font(.body.weight(selected ? .semibold : .regular))
                                    .foregroundStyle(.primary)
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }
                }

                Section("Algorithm Trainer") {
                    ForEach(TrainerSubset.allCases) { subset in
                        let selected = viewModel.isTrainerMode && subset == viewModel.currentTrainerSubset
                        Button {
                            viewModel.selectTrainer(subset: subset)
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: subset == .oll ? "square.grid.3x3" : "arrow.triangle.swap")
                                    .font(.body)
                                    .foregroundStyle(.orange)
                                    .frame(width: 26)
                                Text(subset.displayName)
                                    .font(.body.weight(selected ? .semibold : .regular))
                                    .foregroundStyle(.primary)
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Puzzle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
