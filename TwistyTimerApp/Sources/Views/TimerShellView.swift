import SwiftUI
import TwistyTimerCore

struct TimerShellView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    var body: some View {
        let theme = settings.activeTheme
        let hideChrome = viewModel.isTimerActiveOrInspecting || viewModel.timerPhase == .ready

        ZStack {
            ThemeBackgroundView(theme: theme)

            VStack(spacing: 0) {
                // Floating Header Card
                if !hideChrome {
                    headerCard(theme: theme)
                        .padding(.horizontal, 12)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // 3-Page Content
                Group {
                    if settings.tabSwipingEnabled && !hideChrome {
                        TabView(selection: $viewModel.activeTab) {
                            TimerView(viewModel: viewModel, settings: settings)
                                .tag(0)
                            TimesListView(viewModel: viewModel, settings: settings)
                                .tag(1)
                            StatsGraphView(viewModel: viewModel, settings: settings)
                                .tag(2)
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                    } else {
                        switch viewModel.activeTab {
                        case 0:
                            TimerView(viewModel: viewModel, settings: settings)
                        case 1:
                            TimesListView(viewModel: viewModel, settings: settings)
                        default:
                            StatsGraphView(viewModel: viewModel, settings: settings)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Floating Bottom Tab Bar
                if !hideChrome {
                    bottomTabBar(theme: theme)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: settings.animationDuration), value: hideChrome)
        }
        .statusBarHidden(viewModel.timerPhase == .running)
    }

    private func headerCard(theme: AppTheme) -> some View {
        HStack(spacing: 8) {
            if viewModel.isSelectionMode {
                Button {
                    viewModel.isSelectionMode = false
                    viewModel.selectedSolveIDs.removeAll()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(theme.baseTimerTextColor)
                        .frame(width: 40, height: 40)
                }

                Text("\(viewModel.selectedSolveIDs.count) selected")
                    .font(.quicksand(17, bold: true))
                    .foregroundStyle(theme.baseTimerTextColor)

                Spacer()

                Button {
                    viewModel.deleteSelectedSolves()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(theme.baseTimerTextColor)
                        .frame(width: 40, height: 40)
                }
            } else {
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        viewModel.isDrawerOpen = true
                    }
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(theme.baseTimerTextColor)
                        .frame(width: 40, height: 40)
                }

                Spacer()

                Button {
                    if case .trainer(let subset) = viewModel.destination {
                        viewModel.activeSheet = .trainerPicker(subset)
                    } else {
                        viewModel.activeSheet = .puzzlePicker
                    }
                } label: {
                    VStack(spacing: 1) {
                        HStack(spacing: 4) {
                            Text(viewModel.headerTitle)
                                .font(.quicksand(17, bold: true))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 11, weight: .bold))
                        }
                        Text(viewModel.headerSubtitle)
                            .font(.quicksand(12))
                            .opacity(0.85)
                    }
                    .foregroundStyle(theme.baseTimerTextColor)
                }

                Spacer()

                HStack(spacing: 2) {
                    if viewModel.activeTab == 1 || viewModel.activeTab == 2 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                viewModel.toggleHistory()
                            }
                        } label: {
                            Image(systemName: viewModel.showHistory ? "clock.arrow.circlepath" : "clock")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(viewModel.showHistory ? theme.accentColor : theme.baseTimerTextColor)
                                .rotationEffect(.degrees(viewModel.showHistory ? -135 : 0))
                                .frame(width: 36, height: 40)
                        }
                    }

                    Button {
                        viewModel.activeSheet = .categoryPicker
                    } label: {
                        Image(systemName: "tag")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(theme.baseTimerTextColor)
                            .frame(width: 36, height: 40)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 54)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(settings.transparentHeaderBackground ? Color.clear : theme.actionBarColor)
                .shadow(color: .black.opacity(settings.transparentHeaderBackground ? 0 : 0.14), radius: 6, y: 2)
        )
    }

    private func bottomTabBar(theme: AppTheme) -> some View {
        HStack(spacing: 0) {
            tabButton(index: 0, icon: "timer", label: "Timer", theme: theme)
            tabButton(index: 1, icon: "list.bullet", label: "Times", theme: theme)
            tabButton(index: 2, icon: "chart.xyaxis.line", label: "Stats", theme: theme)
        }
        .frame(height: 48)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(theme.tabBarColor)
                .shadow(color: .black.opacity(0.16), radius: 6, y: 2)
        )
    }

    private func tabButton(index: Int, icon: String, label: String, theme: AppTheme) -> some View {
        let isSelected = viewModel.activeTab == index
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.activeTab = index
            }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: isSelected ? .bold : .medium))
                Text(label)
                    .font(.quicksand(10, bold: isSelected))
            }
            .foregroundStyle(isSelected ? theme.baseTimerTextColor : theme.tabIconFadedColor)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.plain)
    }
}
