import SwiftUI

struct AboutView: View {
    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    Image(systemName: "cube.transparent.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Twisty Timer (Unofficial Port)")
                            .font(.title2.weight(.bold))
                        Text("Version 4.7.0 — Unofficial iOS SwiftUI Port")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
            }

            Section("Credits") {
                Text("This is an unofficial, independent iOS port of the Android app Twisty Timer (originally created by Ariovaldo Neto under GNU GPL v3). It is not affiliated with, maintained by, or endorsed by the original author.")
                    .font(.subheadline)
                Text("Inspired by Prisma Puzzle Timer, TNoodle, and PlusTimer. 3×3 cross/X-cross and Kociemba two-phase solver ported cleanly to pure Swift.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section("Links") {
                if let url = URL(string: "https://github.com/aricneto/TwistyTimer") {
                    Link(destination: url) {
                        Label("Original Android Source (GitHub)", systemImage: "link")
                            .font(.body.weight(.medium))
                    }
                }
                if let url = URL(string: "https://github.com/andrei-akopian/TwistyTimerIOSPort") {
                    Link(destination: url) {
                        Label("iOS Port Source Code (GitHub)", systemImage: "link")
                            .font(.body.weight(.medium))
                    }
                }
            }

            Section("License") {
                Text("GNU General Public License v3.0 (GPL-3.0). Free and open-source software.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}
