import SwiftUI
import TwistyTimerCore

struct TrainerPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings
    let subset: TrainerSubset

    @State private var selectedCases: Set<String> = []

    var body: some View {
        let algSubset: AlgSubset = subset == .oll ? .oll : .pll
        let items = viewModel.database.fetchAlgorithms(subset: algSubset)

        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Button("Select All") {
                        selectedCases = Set(items.map { $0.name })
                        save()
                    }
                    .font(.subheadline.weight(.semibold))

                    Button("Clear All") {
                        selectedCases.removeAll()
                        save()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                    Spacer()

                    Text("\(selectedCases.count) / \(items.count)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                ScrollView {
                    let columns = [GridItem(.adaptive(minimum: 96, maximum: 130), spacing: 10)]
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(items) { item in
                            let isSelected = selectedCases.contains(item.name)
                            Button {
                                if isSelected {
                                    selectedCases.remove(item.name)
                                } else {
                                    selectedCases.insert(item.name)
                                }
                                save()
                            } label: {
                                VStack(spacing: 6) {
                                    TopLayerCubeView(
                                        state: item.state,
                                        colorScheme: settings.colorScheme,
                                        arrowImageName: item.pllArrowImageName,
                                        cornerRadius: 6,
                                        stickerCornerRadius: 2.5
                                    )
                                    .frame(width: 68, height: 68)
                                    .opacity(isSelected ? 1.0 : 0.45)

                                    HStack(spacing: 4) {
                                        if isSelected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.caption)
                                                .foregroundStyle(Color.accentColor)
                                        }
                                        Text(item.name)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.primary)
                                    }
                                }
                                .padding(8)
                                .frame(maxWidth: .infinity)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(.secondarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                }
            }
            .navigationTitle("Select \(subset.rawValue) Cases")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.generateNewScramble()
                        dismiss()
                    }
                }
            }
            .onAppear {
                selectedCases = settings.trainerSelectedCases(subset: subset, category: viewModel.currentCategory)
            }
        }
    }

    private func save() {
        settings.setTrainerSelectedCases(selectedCases, subset: subset, category: viewModel.currentCategory)
    }
}
