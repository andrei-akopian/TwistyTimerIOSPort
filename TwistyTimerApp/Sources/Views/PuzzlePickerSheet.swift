import SwiftUI
import TwistyTimerCore

struct PuzzlePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            List {
                ForEach(PuzzleType.allCases) { puzzle in
                    Button {
                        viewModel.selectPuzzle(puzzle)
                        dismiss()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: puzzle.sfSymbolName)
                                .font(.system(size: 18))
                                .foregroundStyle(Color(hex: settings.activeTheme.actionBar))
                                .frame(width: 28)
                            Text(puzzle.displayName)
                                .font(.quicksand(16, bold: puzzle == viewModel.currentPuzzle))
                                .foregroundStyle(.primary)
                            Spacer()
                            if puzzle == viewModel.currentPuzzle {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                        .padding(.vertical, 4)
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
