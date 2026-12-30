import SwiftUI
import TwistyTimerCore
import UIKit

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

                    // Mastery progress card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Learning Progress")
                                .font(.headline)
                            Spacer()
                            Text("\(Int(draftProgress))%")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(Int(draftProgress) >= 100 ? .green : Color.accentColor)
                        }

                        Picker("Mastery Preset", selection: Binding(
                            get: {
                                let p = Int(draftProgress)
                                if p == 0 { return 0 }
                                if p == 50 { return 50 }
                                if p == 100 { return 100 }
                                return -1
                            },
                            set: { preset in
                                guard preset >= 0 else { return }
                                draftProgress = Double(preset)
                                item.progress = preset
                                viewModel.updateAlgorithmProgress(item, progress: preset)
                            }
                        )) {
                            Text("New").tag(0)
                            Text("Learning").tag(50)
                            Text("Mastered").tag(100)
                        }
                        .pickerStyle(.segmented)

                        Slider(value: $draftProgress, in: 0...100, step: 5) { editing in
                            if !editing {
                                item.progress = Int(draftProgress)
                                viewModel.updateAlgorithmProgress(item, progress: item.progress)
                            }
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                    .padding(.horizontal, 16)

                    // Algorithms list or editor
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Algorithms")
                                .font(.headline)
                            Spacer()
                            if isEditingAlgs {
                                Button("Save") {
                                    item.algs = draftAlgs
                                    viewModel.updateAlgorithmAlgs(item, newAlgs: draftAlgs)
                                    isEditingAlgs = false
                                }
                                .font(.subheadline.weight(.semibold))
                            } else {
                                Button("Edit") {
                                    draftAlgs = item.algs
                                    isEditingAlgs = true
                                }
                                .font(.subheadline.weight(.semibold))

                                Button("Revert") {
                                    showRevertConfirm = true
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.orange)
                            }
                        }

                        if isEditingAlgs {
                            TextEditor(text: $draftAlgs)
                                .font(.body.monospaced())
                                .frame(minHeight: 150)
                                .padding(6)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemBackground)))
                        } else {
                            ForEach(Array(item.algLines.enumerated()), id: \.offset) { idx, line in
                                HStack(alignment: .center, spacing: 10) {
                                    Text(line)
                                        .font(.system(.body, design: .rounded).weight(idx == 0 ? .semibold : .regular))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Button {
                                        UIPasteboard.general.string = line
                                        viewModel.showToast("Algorithm copied")
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Copy algorithm")
                                }
                                .padding(.vertical, 6)
                                if idx < item.algLines.count - 1 {
                                    Divider()
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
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
