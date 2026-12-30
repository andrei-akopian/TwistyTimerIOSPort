import SwiftUI
import TwistyTimerCore

struct ThemePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // System Adaptive Theme Highlight
                    if let systemTheme = AppTheme.allThemes.first(where: { $0.isSystemAdaptive }) {
                        let selected = settings.themeId == systemTheme.id
                        Button {
                            settings.themeId = systemTheme.id
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "circle.lefthalf.filled")
                                    .font(.title2)
                                    .foregroundStyle(Color.accentColor)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("System (Auto Light / Dark)")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("Adapts automatically to iOS appearance")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(selected ? Color.accentColor : .clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)
                    }

                    // Custom Themes Grid
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Custom Timer Themes")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)

                        let columns = [GridItem(.adaptive(minimum: 100, maximum: 140), spacing: 10)]
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(AppTheme.allThemes.filter { !$0.isSystemAdaptive }) { theme in
                                let selected = theme.id == settings.themeId
                                Button {
                                    settings.themeId = theme.id
                                } label: {
                                    VStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color(hex: theme.gradientStart), Color(hex: theme.gradientEnd)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .frame(height: 58)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(selected ? Color.accentColor : Color.black.opacity(0.1), lineWidth: selected ? 3 : 1)
                                            )
                                            .overlay {
                                                if selected {
                                                    Image(systemName: "checkmark.circle.fill")
                                                        .font(.title3)
                                                        .foregroundStyle(Color(hex: theme.timerText))
                                                }
                                            }
                                        Text(theme.name)
                                            .font(.caption.weight(selected ? .semibold : .regular))
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // Timer Text Color
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Timer Text Color")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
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
                                                        .stroke(selected ? Color.accentColor : Color(.separator), lineWidth: selected ? 3 : 1)
                                                )
                                            Text(style.name)
                                                .font(.caption2.weight(selected ? .semibold : .regular))
                                                .foregroundStyle(.primary)
                                        }
                                        .frame(width: 62)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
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
