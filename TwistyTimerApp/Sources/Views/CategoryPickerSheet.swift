import SwiftUI
import TwistyTimerCore

struct CategoryPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var categories: [String] = []
    @State private var showAddPrompt = false
    @State private var newCategoryName = ""
    @State private var renameTarget: String?
    @State private var renameText = ""
    @State private var deleteTarget: String?

    var body: some View {
        NavigationStack {
            List {
                ForEach(categories, id: \.self) { category in
                    Button {
                        viewModel.selectCategory(category)
                        dismiss()
                    } label: {
                        HStack {
                            Text(category)
                                .font(.quicksand(16, bold: category == viewModel.currentCategory))
                                .foregroundStyle(.primary)
                            Spacer()
                            if category == viewModel.currentCategory {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            deleteTarget = category
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        Button {
                            renameTarget = category
                            renameText = category
                        } label: {
                            Label("Rename", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                    .contextMenu {
                        Button {
                            renameTarget = category
                            renameText = category
                        } label: {
                            Label("Rename", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            deleteTarget = category
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("Categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        newCategoryName = ""
                        showAddPrompt = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .onAppear {
                refreshCategories()
            }
            .alert("New Category", isPresented: $showAddPrompt) {
                TextField("Category name (2-32 chars)", text: $newCategoryName)
                Button("Create") {
                    let trimmed = newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard trimmed.count >= 2 && trimmed.count <= 32 else { return }
                    viewModel.database.ensureSubtypeExists(puzzle: viewModel.activePuzzleKey, subtype: trimmed)
                    refreshCategories()
                    viewModel.selectCategory(trimmed)
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Rename Category", isPresented: Binding(
                get: { renameTarget != nil },
                set: { if !$0 { renameTarget = nil } }
            )) {
                TextField("New name", text: $renameText)
                Button("Rename") {
                    guard let oldName = renameTarget else { return }
                    let trimmed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard trimmed.count >= 2 && trimmed.count <= 32 else { return }
                    viewModel.database.renameSubtype(puzzle: viewModel.activePuzzleKey, oldName: oldName, newName: trimmed)
                    if case .trainer(let subset) = viewModel.destination {
                        settings.renameTrainerCategory(subset: subset, from: oldName, to: trimmed)
                    }
                    renameTarget = nil
                    refreshCategories()
                    viewModel.selectCategory(trimmed)
                }
                Button("Cancel", role: .cancel) { renameTarget = nil }
            }
            .alert("Delete Category?", isPresented: Binding(
                get: { deleteTarget != nil },
                set: { if !$0 { deleteTarget = nil } }
            )) {
                Button("Delete", role: .destructive) {
                    guard let target = deleteTarget else { return }
                    viewModel.database.deleteSubtype(puzzle: viewModel.activePuzzleKey, subtype: target)
                    deleteTarget = nil
                    refreshCategories()
                    let fallback = categories.first ?? "Normal"
                    viewModel.selectCategory(fallback)
                }
                Button("Cancel", role: .cancel) { deleteTarget = nil }
            } message: {
                if let target = deleteTarget {
                    Text("All solves in \"\(target)\" will be permanently deleted.")
                }
            }
        }
    }

    private func refreshCategories() {
        viewModel.database.ensureSubtypeExists(puzzle: viewModel.activePuzzleKey, subtype: viewModel.currentCategory)
        categories = viewModel.database.getAllSubtypes(for: viewModel.activePuzzleKey)
    }
}
