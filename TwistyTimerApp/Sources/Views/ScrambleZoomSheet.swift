import SwiftUI
import TwistyTimerCore

struct ScrambleZoomSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Text(viewModel.currentScramble)
                        .font(.system(.title3, design: .monospaced).weight(.semibold))
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                        .padding(.horizontal)

                    if let visual = viewModel.scrambleVisualState {
                        let p = viewModel.isTrainerMode ? PuzzleType.threeByThree : viewModel.currentPuzzle
                        ScramblePreviewView(visualState: visual, colorScheme: settings.colorScheme)
                            .aspectRatio(p.previewAspectRatio, contentMode: .fit)
                            .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(viewModel.headerTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
