import SwiftUI
import TwistyTimerCore

struct RootContainerView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        ZStack(alignment: .leading) {
            Group {
                switch viewModel.destination {
                case .timer, .trainer:
                    TimerShellView(viewModel: viewModel, settings: settings)
                case .algorithms(let subset):
                    AlgListView(viewModel: viewModel, settings: settings, subset: subset)
                }
            }
            .disabled(viewModel.isDrawerOpen)

            // Scrim overlay
            if viewModel.isDrawerOpen {
                Color.black.opacity(0.42)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            viewModel.isDrawerOpen = false
                        }
                    }
                    .transition(.opacity)
            }

            // Slide-out Navigation Drawer
            if viewModel.isDrawerOpen {
                NavigationDrawerView(viewModel: viewModel, settings: settings)
                    .frame(width: min(300, UIScreen.main.bounds.width * 0.8))
                    .transition(.move(edge: .leading))
                    .zIndex(2)
            }

            // Toast overlay
            if let message = viewModel.toastMessage {
                VStack {
                    Spacer()
                    Text(message)
                        .font(.quicksand(14, bold: true))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.black.opacity(0.82)))
                        .padding(.bottom, 74)
                }
                .frame(maxWidth: .infinity)
                .allowsHitTesting(false)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(3)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: viewModel.isDrawerOpen)
        .animation(.easeInOut(duration: 0.2), value: viewModel.toastMessage)
        .gesture(
            DragGesture(minimumDistance: 24, coordinateSpace: .local)
                .onEnded { value in
                    if !viewModel.isTimerActiveOrInspecting {
                        if !viewModel.isDrawerOpen && value.startLocation.x < 24 && value.translation.width > 60 {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                viewModel.isDrawerOpen = true
                            }
                        } else if viewModel.isDrawerOpen && value.translation.width < -60 {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                viewModel.isDrawerOpen = false
                            }
                        }
                    }
                }
        )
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
        case .settings:
            SettingsView(viewModel: viewModel, settings: settings)
        case .about:
            AboutView()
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
