import SwiftUI
import TwistyTimerCore

struct AlgListView: View {
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings
    let subset: AlgSubset

    var body: some View {
        let theme = settings.activeTheme
        ZStack {
            ThemeBackgroundView(theme: theme)

            VStack(spacing: 0) {
                // Header
                HStack {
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
                    VStack(spacing: 1) {
                        Text("Algorithms")
                            .font(.quicksand(17, bold: true))
                        Text(subset.rawValue)
                            .font(.quicksand(12))
                            .opacity(0.85)
                    }
                    .foregroundStyle(theme.baseTimerTextColor)
                    Spacer()
                    Color.clear.frame(width: 40, height: 40)
                }
                .padding(.horizontal, 8)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(settings.transparentHeaderBackground ? Color.clear : theme.actionBarColor)
                        .shadow(color: .black.opacity(settings.transparentHeaderBackground ? 0 : 0.14), radius: 6, y: 2)
                )
                .padding(.horizontal, 12)
                .padding(.top, 8)

                // Grid
                ScrollView {
                    let columns = [GridItem(.adaptive(minimum: 102, maximum: 140), spacing: 10)]
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(viewModel.algorithms) { item in
                            Button {
                                viewModel.activeSheet = .algDetail(item)
                            } label: {
                                VStack(spacing: 6) {
                                    TopLayerCubeView(
                                        state: item.state,
                                        colorScheme: settings.colorScheme,
                                        arrowImageName: item.pllArrowImageName,
                                        cornerRadius: 6,
                                        stickerCornerRadius: 2.5
                                    )
                                    .frame(width: 72, height: 72)

                                    Text(item.name)
                                        .font(.quicksand(13, bold: true))
                                        .foregroundStyle(theme.cardTextColor)

                                    ProgressView(value: Double(item.progress), total: 100)
                                        .tint(item.progress >= 100 ? .green : theme.itemListActionColor)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(theme.cardBgColor)
                                        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                }
            }
        }
    }
}
