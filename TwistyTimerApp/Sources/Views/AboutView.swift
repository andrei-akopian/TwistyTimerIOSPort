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
                        Text("Twisty Timer")
                            .font(.title2.weight(.bold))
                        Text("Version 4.7.0 (iOS SwiftUI Port)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
            }

            Section("Credits") {
                Text("Original Android app created by Ariovaldo Neto (Twisty Timer, GNU GPL v3).")
                    .font(.subheadline)
                Text("Inspired by Prisma Puzzle Timer, TNoodle, and PlusTimer. 3×3 cross/X-cross and Kociemba two-phase solver ported cleanly to pure Swift.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section("Links") {
                if let url = URL(string: "https://github.com/aricneto/TwistyTimer") {
                    Link(destination: url) {
                        Label("Original Source Code (GitHub)", systemImage: "link")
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
