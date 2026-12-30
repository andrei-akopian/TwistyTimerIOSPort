import SwiftUI
import TwistyTimerCore

struct NavigationDrawerView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings
    @State private var trainerExpanded = true
    @State private var algsExpanded = true

    var body: some View {
        let theme = settings.activeTheme
        VStack(alignment: .leading, spacing: 0) {
            // Drawer Header
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [theme.gradientStartColor, theme.gradientEndColor],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                VStack(alignment: .leading, spacing: 4) {
                    Image(systemName: "cube.transparent.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(theme.baseTimerTextColor)
                    Text("Twisty Timer")
                        .font(.quicksand(22, bold: true))
                        .foregroundStyle(theme.baseTimerTextColor)
                    Text("Speedcubing Timer")
                        .font(.quicksand(12))
                        .foregroundStyle(theme.baseTimerTextColor.opacity(0.8))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
                .padding(.top, 54)
            }
            .frame(height: 156)

            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    drawerRow(
                        title: "Timer",
                        icon: "timer",
                        isSelected: viewModel.destination == .timer,
                        theme: theme
                    ) {
                        viewModel.navigate(to: .timer)
                    }

                    // Expandable Trainer
                    DisclosureGroup(isExpanded: $trainerExpanded) {
                        drawerRow(
                            title: "OLL",
                            icon: "square.grid.3x3",
                            isSelected: viewModel.destination == .trainer(.oll),
                            indent: 24,
                            theme: theme
                        ) {
                            viewModel.navigate(to: .trainer(.oll))
                        }
                        drawerRow(
                            title: "PLL",
                            icon: "arrow.triangle.swap",
                            isSelected: viewModel.destination == .trainer(.pll),
                            indent: 24,
                            theme: theme
                        ) {
                            viewModel.navigate(to: .trainer(.pll))
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "scope")
                                .frame(width: 24)
                            Text("Trainer")
                                .font(.quicksand(15, bold: true))
                        }
                        .foregroundStyle(theme.itemListTextColor)
                        .padding(.vertical, 8)
                    }
                    .padding(.horizontal, 16)
                    .tint(theme.itemListTextColor.opacity(0.6))

                    // Expandable Algorithms
                    DisclosureGroup(isExpanded: $algsExpanded) {
                        drawerRow(
                            title: "OLL",
                            icon: "square.grid.3x3.fill",
                            isSelected: viewModel.destination == .algorithms(.oll),
                            indent: 24,
                            theme: theme
                        ) {
                            viewModel.navigate(to: .algorithms(.oll))
                        }
                        drawerRow(
                            title: "PLL",
                            icon: "arrow.left.arrow.right.square",
                            isSelected: viewModel.destination == .algorithms(.pll),
                            indent: 24,
                            theme: theme
                        ) {
                            viewModel.navigate(to: .algorithms(.pll))
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "books.vertical")
                                .frame(width: 24)
                            Text("Algorithms")
                                .font(.quicksand(15, bold: true))
                        }
                        .foregroundStyle(theme.itemListTextColor)
                        .padding(.vertical, 8)
                    }
                    .padding(.horizontal, 16)
                    .tint(theme.itemListTextColor.opacity(0.6))

                    Divider()
                        .padding(.vertical, 8)

                    Text("OTHER")
                        .font(.quicksand(11, bold: true))
                        .foregroundStyle(theme.itemListTextColor.opacity(0.5))
                        .padding(.horizontal, 18)
                        .padding(.bottom, 4)

                    drawerActionRow(title: "Export / Import", icon: "folder", theme: theme) {
                        viewModel.isDrawerOpen = false
                        viewModel.activeSheet = .exportImport
                    }
                    drawerActionRow(title: "App Theme", icon: "paintpalette", theme: theme) {
                        viewModel.isDrawerOpen = false
                        viewModel.activeSheet = .themePicker
                    }
                    drawerActionRow(title: "Cube Color Scheme", icon: "swatchpalette", theme: theme) {
                        viewModel.isDrawerOpen = false
                        viewModel.activeSheet = .colorScheme
                    }

                    Divider()
                        .padding(.vertical, 8)

                    drawerActionRow(title: "Settings", icon: "gearshape", theme: theme) {
                        viewModel.isDrawerOpen = false
                        viewModel.activeSheet = .settings
                    }
                    drawerActionRow(title: "About", icon: "questionmark.circle", theme: theme) {
                        viewModel.isDrawerOpen = false
                        viewModel.activeSheet = .about
                    }
                }
                .padding(.vertical, 12)
            }
            .background(theme.itemListBgColor)
        }
        .background(theme.itemListBgColor)
        .ignoresSafeArea(edges: .vertical)
        .shadow(color: .black.opacity(0.25), radius: 12, x: 4, y: 0)
    }

    private func drawerRow(
        title: String,
        icon: String,
        isSelected: Bool,
        indent: CGFloat = 0,
        theme: AppTheme,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .frame(width: 24)
                Text(title)
                    .font(.quicksand(15, bold: isSelected))
                Spacer()
            }
            .foregroundStyle(isSelected ? theme.itemListActionColor : theme.itemListTextColor)
            .padding(.leading, 16 + indent)
            .padding(.trailing, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? theme.itemListSelectedBgColor : .clear)
                    .padding(.horizontal, 8)
            )
        }
        .buttonStyle(.plain)
    }

    private func drawerActionRow(
        title: String,
        icon: String,
        theme: AppTheme,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .frame(width: 24)
                Text(title)
                    .font(.quicksand(15))
                Spacer()
            }
            .foregroundStyle(theme.itemListTextColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}
