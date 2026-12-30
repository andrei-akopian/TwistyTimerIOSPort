import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: "cube.transparent.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Twisty Timer")
                                .font(.quicksand(22, bold: true))
                            Text("Version 4.7.0 (iOS SwiftUI Port)")
                                .font(.quicksand(13))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section("Credits") {
                    Text("Original Android app created by Ariovaldo Neto (Twisty Timer, GNU GPL v3).")
                        .font(.quicksand(13.5))
                    Text("Inspired by Prisma Puzzle Timer, TNoodle, and PlusTimer. 3x3 cross/X-cross and Kociemba two-phase solver ported cleanly to pure Swift.")
                        .font(.quicksand(13.5))
                        .foregroundStyle(.secondary)
                }

                Section("Links") {
                    if let url = URL(string: "https://github.com/aricneto/TwistyTimer") {
                        Link(destination: url) {
                            Label("Original Source Code (GitHub)", systemImage: "link")
                                .font(.quicksand(14, bold: true))
                        }
                    }
                }

                Section("License") {
                    Text("GNU General Public License v3.0 (GPL-3.0). Free and open-source software.")
                        .font(.quicksand(13))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
