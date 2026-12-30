import SwiftUI
import TwistyTimerCore

struct AlgDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings
    @State var item: AlgorithmItem

    @State private var isEditingAlgs = false
    @State private var draftAlgs = ""
    @State private var showRevertConfirm = false
    @State private var draftProgress: Double

    init(viewModel: AppViewModel, settings: AppSettings, item: AlgorithmItem) {
        self.viewModel = viewModel
        self.settings = settings
        _item = State(initialValue: item)
        _draftProgress = State(initialValue: Double(item.progress))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    TopLayerCubeView(
                        state: item.state,
                        colorScheme: settings.colorScheme,
                        arrowImageName: item.pllArrowImageName,
                        cornerRadius: 12,
                        stickerCornerRadius: 5
                    )
                    .frame(width: 170, height: 170)
                    .padding(.top, 12)

                    // Progress control
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Learning Progress")
                                .font(.quicksand(14, bold: true))
                            Spacer()
                            Text("\(Int(draftProgress))%")
                                .font(.quicksand(14, bold: true))
                                .monospacedDigit()
                                .foregroundStyle(Int(draftProgress) >= 100 ? .green : .accentColor)
                        }
                        Slider(value: $draftProgress, in: 0...100, step: 5) { editing in
                            if !editing {
                                item.progress = Int(draftProgress)
                                viewModel.updateAlgorithmProgress(item, progress: item.progress)
                            }
                        }
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
                    .padding(.horizontal)

                    // Algorithms list or editor
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Algorithms")
                                .font(.quicksand(14, bold: true))
                            Spacer()
                            if isEditingAlgs {
                                Button("Save") {
                                    item.algs = draftAlgs
                                    viewModel.updateAlgorithmAlgs(item, newAlgs: draftAlgs)
                                    isEditingAlgs = false
                                }
                                .font(.quicksand(13, bold: true))
                            } else {
                                Button("Edit") {
                                    draftAlgs = item.algs
                                    isEditingAlgs = true
                                }
                                .font(.quicksand(13, bold: true))

                                Button("Revert") {
                                    showRevertConfirm = true
                                }
                                .font(.quicksand(13, bold: true))
                                .foregroundStyle(.orange)
                            }
                        }

                        if isEditingAlgs {
                            TextEditor(text: $draftAlgs)
                                .font(.quicksand(14))
                                .frame(minHeight: 140)
                                .padding(6)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemBackground)))
                        } else {
                            ForEach(Array(item.algLines.enumerated()), id: \.offset) { idx, line in
                                Text(line)
                                    .font(.quicksand(15, bold: idx == 0))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 4)
                                if idx < item.algLines.count - 1 {
                                    Divider()
                                }
                            }
                        }
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
                    .padding(.horizontal)
                }
                .padding(.bottom, 24)
            }
            .navigationTitle(item.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Revert Algorithms?", isPresented: $showRevertConfirm) {
                Button("Revert", role: .destructive) {
                    let defaults = DefaultAlgorithms.defaultAlgs(subset: item.subset, name: item.name)
                    item.algs = defaults
                    viewModel.revertAlgorithmToDefault(item)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Restore the default algorithms for \(item.name)?")
            }
        }
    }
}
