import SwiftUI
import TwistyTimerCore

struct RootContainerView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        ZStack {
            TabView(selection: $viewModel.selectedMainTab) {
                NavigationStack {
                    TimerView(viewModel: viewModel, settings: settings)
                        .toolbar(viewModel.isTimerChromeHidden ? .hidden : .visible, for: .tabBar)
                        .toolbar(viewModel.isTimerChromeHidden ? .hidden : .visible, for: .navigationBar)
                }
                .tabItem {
                    Label("Timer", systemImage: "timer")
                }
                .tag(MainTab.timer)

                NavigationStack {
                    TimesListView(viewModel: viewModel, settings: settings)
                }
                .tabItem {
                    Label("Solves", systemImage: "list.bullet.rectangle")
                }
                .tag(MainTab.solves)

                NavigationStack {
                    StatsGraphView(viewModel: viewModel, settings: settings)
                }
                .tabItem {
                    Label("Stats", systemImage: "chart.xyaxis.line")
                }
                .tag(MainTab.stats)

                NavigationStack {
                    AlgListView(viewModel: viewModel, settings: settings)
                }
                .tabItem {
                    Label("Algorithms", systemImage: "square.grid.3x3")
                }
                .tag(MainTab.algorithms)

                NavigationStack {
                    SettingsView(viewModel: viewModel, settings: settings)
                }
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
                .tag(MainTab.settings)
            }
            .tint(settings.activeTheme.isSystemAdaptive ? Color.accentColor : settings.activeTheme.itemListActionColor)

            // Toast overlay
            if let message = viewModel.toastMessage {
                VStack {
                    Spacer()
                    Text(message)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(.black.opacity(0.82), in: Capsule())
                        .padding(.bottom, 96)
                }
                .frame(maxWidth: .infinity)
                .allowsHitTesting(false)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.toastMessage)
        .sheet(item: $viewModel.activeSheet) { sheet in
            sheetContent(for: sheet)
        }
    }

    @ViewBuilder
    private func sheetContent(for sheet: ActiveSheet) -> some View {
        switch sheet {
        case .puzzlePicker:
            PuzzlePickerSheet(viewModel: viewModel, settings: settings)
        case .categoryPicker:
            CategoryPickerSheet(viewModel: viewModel, settings: settings)
        case .trainerPicker(let subset):
            TrainerPickerSheet(viewModel: viewModel, settings: settings, subset: subset)
        case .themePicker:
            ThemePickerSheet(settings: settings)
        case .colorScheme:
            ColorSchemeSheet(settings: settings)
        case .exportImport:
            ExportImportSheet(viewModel: viewModel, settings: settings)
        case .addTime:
            AddTimeSheet(viewModel: viewModel, settings: settings)
        case .scrambleHints:
            ScrambleHintsSheet(viewModel: viewModel, settings: settings)
        case .scrambleZoom:
            ScrambleZoomSheet(viewModel: viewModel, settings: settings)
        case .solveDetail(let solve):
            SolveDetailSheet(viewModel: viewModel, settings: settings, solve: solve)
        case .algDetail(let item):
            AlgDetailSheet(viewModel: viewModel, settings: settings, item: item)
        }
    }
}
