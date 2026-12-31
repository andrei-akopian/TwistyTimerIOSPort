import SwiftUI

struct AboutView: View {
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "4.7.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "60"
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.accentColor.opacity(0.14))
                            .frame(width: 60, height: 60)
                        Image(systemName: "cube.transparent.fill")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Twisty Timer Port")
                            .font(.title2.weight(.bold))
                        Text("Version \(appVersion) (\(buildNumber))")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text("Unofficial iOS Port")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.vertical, 6)
            }

            Section("Credits") {
                Text("Maintained by Andrei Akopian as an unofficial, independent SwiftUI port of the Android app Twisty Timer (originally created by Ariovaldo Neto under GNU GPL v3). It is not affiliated with, maintained by, or endorsed by the original author.")
                    .font(.subheadline)
                Text("Scramble generation uses Swift ports of WCA TNoodle v0.12.0 solvers (including Chen Shuang's min2phase, sq12phase, and threephase algorithms). Inspired by Prisma Puzzle Timer and PlusTimer. 3×3 cross and X-cross hints ported to pure Swift.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section("Links") {
                linkRow("iOS Port Source Code (GitHub)", systemImage: "chevron.left.forwardslash.chevron.right", urlString: "https://github.com/andrei-akopian/TwistyTimerIOSPort")
                linkRow("Report an Issue / Feedback", systemImage: "bubble.left.and.exclamationmark.bubble.right", urlString: "https://github.com/andrei-akopian/TwistyTimerIOSPort/issues")
                linkRow("Privacy Policy", systemImage: "hand.raised", urlString: "https://github.com/andrei-akopian/TwistyTimerIOSPort/blob/main/PRIVACY.md")
                linkRow("Original Android Source (GitHub)", systemImage: "link", urlString: "https://github.com/aricneto/TwistyTimer")
            }

            Section("License") {
                Text("GNU General Public License v3.0 (GPL-3.0). Free and open-source software.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                linkRow("View GPL-3.0 License", systemImage: "doc.text", urlString: "https://github.com/andrei-akopian/TwistyTimerIOSPort/blob/main/LICENSE")
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func linkRow(_ title: String, systemImage: String, urlString: String) -> some View {
        if let url = URL(string: urlString) {
            Link(destination: url) {
                HStack {
                    Label(title, systemImage: systemImage)
                        .font(.body.weight(.medium))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}
