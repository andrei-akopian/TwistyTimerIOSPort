import SwiftUI
import TwistyTimerCore

struct SolveDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings
    @State var solve: Solve

    @State private var showScrambleImage = true
    @State private var editingComment = false
    @State private var commentDraft = ""

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy, HH:mm"
        return f
    }()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // Time Header
                    VStack(spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(solve.penalty == .dnf ? "DNF" : TimeFormatter.convertTimeToString(solve.time))
                                .font(.quicksand(46, bold: true))
                                .monospacedDigit()
                            if solve.penalty == .plusTwo {
                                Text("+2")
                                    .font(.quicksand(18, bold: true))
                                    .foregroundStyle(.orange)
                            }
                        }
                        Text(dateFormatter.string(from: Date(timeIntervalSince1970: Double(solve.date) / 1000.0)))
                            .font(.quicksand(13))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)

                    // Penalty picker
                    Picker("Penalty", selection: Binding(
                        get: { solve.penalty },
                        set: { newPen in
                            solve = solve.applyingPenalty(newPen)
                            viewModel.updateSolve(solve)
                        }
                    )) {
                        Text("OK").tag(Penalty.none)
                        Text("+2").tag(Penalty.plusTwo)
                        Text("DNF").tag(Penalty.dnf)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // Comment
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Comment", systemImage: "text.bubble")
                                .font(.quicksand(14, bold: true))
                            Spacer()
                            Button("Edit") {
                                commentDraft = solve.comment
                                editingComment = true
                            }
                            .font(.quicksand(13, bold: true))
                        }
                        if solve.comment.isEmpty {
                            Text("No comment")
                                .font(.quicksand(13))
                                .foregroundStyle(.secondary)
                        } else {
                            Text(solve.comment)
                                .font(.quicksand(14))
                        }
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
                    .padding(.horizontal)

                    // Scramble & preview
                    if !solve.scramble.isEmpty {
                        VStack(spacing: 12) {
                            Button {
                                withAnimation { showScrambleImage.toggle() }
                            } label: {
                                HStack {
                                    Text(solve.scramble)
                                        .font(.quicksand(14))
                                        .multilineTextAlignment(.leading)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: showScrambleImage ? "chevron.up" : "chevron.down")
                                        .foregroundStyle(.secondary)
                                }
                            }

                            if showScrambleImage {
                                let pType = PuzzleType(rawValue: solve.puzzle) ?? .threeByThree
                                let visual = PuzzleVisualState.simulate(puzzle: pType, scramble: solve.scramble)
                                ScramblePreviewView(visualState: visual, colorScheme: settings.colorScheme)
                                    .frame(maxWidth: .infinity)
                                    .aspectRatio(pType.previewAspectRatio, contentMode: .fit)
                                    .frame(maxHeight: 200)
                            }
                        }
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
                        .padding(.horizontal)
                    }

                    // Actions
                    VStack(spacing: 10) {
                        let shareText = "\(TimeFormatter.convertTimeToString(solve.time))s\n\(solve.comment)\n\(solve.scramble)"
                        ShareLink(item: shareText) {
                            Label("Share Solve", systemImage: "square.and.arrow.up")
                                .font(.quicksand(15, bold: true))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.accentColor.opacity(0.15)))
                        }

                        Button {
                            solve.isHistory.toggle()
                            viewModel.updateSolve(solve)
                            viewModel.showToast(solve.isHistory ? "Moved to history" : "Moved to session")
                            dismiss()
                        } label: {
                            Label(
                                solve.isHistory ? "Move to Session" : "Move to History",
                                systemImage: solve.isHistory ? "arrow.uturn.backward.circle" : "archivebox"
                            )
                            .font(.quicksand(15, bold: true))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                        }

                        Button(role: .destructive) {
                            viewModel.deleteSolve(id: solve.id)
                            dismiss()
                        } label: {
                            Label("Delete Solve", systemImage: "trash")
                                .font(.quicksand(15, bold: true))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.red.opacity(0.12)))
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 24)
            }
            .navigationTitle("Solve Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Edit Comment", isPresented: $editingComment) {
                TextField("Comment", text: $commentDraft)
                Button("Save") {
                    solve.comment = commentDraft
                    viewModel.updateSolve(solve)
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
