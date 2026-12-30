import SwiftUI
import TwistyTimerCore

struct ThemePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Background Themes")
                        .font(.quicksand(15, bold: true))
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                    let columns = [GridItem(.adaptive(minimum: 100, maximum: 140), spacing: 10)]
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(AppTheme.allThemes) { theme in
                            let selected = theme.id == settings.themeId
                            Button {
                                settings.themeId = theme.id
                            } label: {
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(
                                            LinearGradient(
                                                colors: [theme.gradientStartColor, theme.gradientEndColor],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .frame(height: 60)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(selected ? Color.blue : Color.black.opacity(0.12), lineWidth: selected ? 3 : 1)
                                        )
                                        .overlay {
                                            if selected {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.system(size: 20))
                                                    .foregroundStyle(theme.baseTimerTextColor)
                                            }
                                        }
                                    Text(theme.name)
                                        .font(.quicksand(11.5, bold: selected))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)

                    Text("Timer Text Color")
                        .font(.quicksand(15, bold: true))
                        .padding(.horizontal, 16)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(TimerTextStyle.allStyles) { style in
                                let selected = style.id == settings.textStyleId
                                Button {
                                    settings.textStyleId = style.id
                                } label: {
                                    VStack(spacing: 4) {
                                        Circle()
                                            .fill(style.hexColor.map { Color(hex: $0) } ?? settings.activeTheme.baseTimerTextColor)
                                            .frame(width: 36, height: 36)
                                            .overlay(
                                                Circle()
                                                    .stroke(selected ? Color.blue : Color.black.opacity(0.2), lineWidth: selected ? 3 : 1)
                                            )
                                        Text(style.name)
                                            .font(.quicksand(11, bold: selected))
                                            .foregroundStyle(.primary)
                                    }
                                    .frame(width: 66)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 12)
                    }
                }
                .padding(.bottom, 24)
            }
            .navigationTitle("App Theme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
