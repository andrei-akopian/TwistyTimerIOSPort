import SwiftUI
import TwistyTimerCore

struct AlgListView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings
    @State private var searchQuery = ""

    private var filteredAlgorithms: [AlgorithmItem] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return viewModel.algorithms }
        return viewModel.algorithms.filter {
            $0.name.localizedCaseInsensitiveContains(q) || $0.algs.localizedCaseInsensitiveContains(q)
        }
    }

    private var masteredCount: Int {
        viewModel.algorithms.filter { $0.progress >= 100 }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Picker("Subset", selection: Binding(
                    get: { viewModel.activeAlgSubset },
                    set: { viewModel.reloadAlgorithms(subset: $0) }
                )) {
                    Text("OLL (57)").tag(AlgSubset.oll)
                    Text("PLL (21)").tag(AlgSubset.pll)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                // Completion summary card
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(masteredCount) / \(viewModel.algorithms.count) Mastered")
                            .font(.subheadline.weight(.semibold))
                        ProgressView(value: Double(masteredCount), total: Double(max(1, viewModel.algorithms.count)))
                            .tint(.green)
                    }

                    Button {
                        let trainerSubset: TrainerSubset = viewModel.activeAlgSubset == .oll ? .oll : .pll
                        viewModel.selectTrainer(subset: trainerSubset, switchToTimerTab: true)
                    } label: {
                        Label("Practice", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                .padding(.horizontal, 16)

                // Grid
                let columns = [GridItem(.adaptive(minimum: 102, maximum: 140), spacing: 10)]
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(filteredAlgorithms) { item in
                        Button {
                            viewModel.activeSheet = .algDetail(item)
                        } label: {
                            VStack(spacing: 8) {
                                TopLayerCubeView(
                                    state: item.state,
                                    colorScheme: settings.colorScheme,
                                    arrowImageName: item.pllArrowImageName,
                                    cornerRadius: 6,
                                    stickerCornerRadius: 2.5
                                )
                                .frame(width: 72, height: 72)

                                Text(item.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)

                                ProgressView(value: Double(item.progress), total: 100)
                                    .tint(item.progress >= 100 ? .green : Color.accentColor)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .padding(.top, 4)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Algorithms")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $searchQuery, prompt: "Search cases or algorithms")
        .onAppear {
            if viewModel.algorithms.isEmpty {
                viewModel.reloadAlgorithms(subset: viewModel.activeAlgSubset)
            }
        }
    }
}
