import SwiftUI
import TwistyTimerCore
import UniformTypeIdentifiers

private struct TextExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText] }
    var text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let str = String(data: data, encoding: .utf8) {
            self.text = str
        } else {
            self.text = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

struct ExportImportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: AppViewModel
    @Bindable var settings: AppSettings

    @State private var format: ExportImportFormat = .backup
    @State private var targetPuzzle: PuzzleType = .threeByThree
    @State private var targetCategory: String = "Normal"
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var exportDoc = TextExportDocument(text: "")
    @State private var exportFilename = "Backup.txt"
    @State private var importSummary: ImportSummary?
    @State private var showSummaryAlert = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Format") {
                    Picker("File Format", selection: $format) {
                        Text("Backup (All Puzzles)").tag(ExportImportFormat.backup)
                        Text("External (Single Puzzle)").tag(ExportImportFormat.external)
                    }
                    .pickerStyle(.segmented)

                    if format == .backup {
                        Text("Exports/imports all solves across every puzzle and category in Twisty Timer's semicolon-CSV backup format. Duplicate solves are automatically skipped on import.")
                            .font(.quicksand(12))
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Exports/imports solves for a single puzzle and category in the standard \"time\";\"scramble\";\"ISO8601Date\" format.")
                            .font(.quicksand(12))
                            .foregroundStyle(.secondary)
                    }
                }

                if format == .external {
                    Section("Target Puzzle & Category") {
                        Picker("Puzzle", selection: $targetPuzzle) {
                            ForEach(PuzzleType.allCases) { p in
                                Text(p.displayName).tag(p)
                            }
                        }
                        TextField("Category", text: $targetCategory)
                    }
                }

                Section("Actions") {
                    Button {
                        prepareExport()
                    } label: {
                        Label("Export Solves", systemImage: "square.and.arrow.up")
                            .font(.quicksand(15, bold: true))
                    }

                    Button {
                        showImporter = true
                    } label: {
                        Label("Import Solves", systemImage: "square.and.arrow.down")
                            .font(.quicksand(15, bold: true))
                    }
                }
            }
            .navigationTitle("Export / Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                targetPuzzle = viewModel.currentPuzzle
                targetCategory = viewModel.currentCategory
            }
            .fileExporter(
                isPresented: $showExporter,
                document: exportDoc,
                contentType: .plainText,
                defaultFilename: exportFilename
            ) { result in
                switch result {
                case .success:
                    viewModel.showToast("Export complete")
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.plainText, .commaSeparatedText, .text]
            ) { result in
                handleImport(result)
            }
            .alert("Import Complete", isPresented: $showSummaryAlert) {
                Button("OK") {}
            } message: {
                if let s = importSummary {
                    Text("Imported: \(s.successes)\nDuplicates skipped: \(s.duplicates)\nParse errors: \(s.parseErrors)")
                }
            }
            .alert("Error", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func prepareExport() {
        let cat = targetCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Normal" : targetCategory
        switch format {
        case .backup:
            let solves = viewModel.database.fetchAllSolves()
            exportDoc = TextExportDocument(text: ExportImportService.exportBackup(solves: solves))
            exportFilename = ExportImportService.backupFileName()
        case .external:
            let solves = viewModel.database.fetchAllSolves(puzzle: targetPuzzle.rawValue, subtype: cat)
            exportDoc = TextExportDocument(text: ExportImportService.exportExternal(solves: solves))
            exportFilename = ExportImportService.externalFileName(puzzle: targetPuzzle.rawValue, category: cat)
        }
        showExporter = true
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            errorMessage = error.localizedDescription
        case .success(let url):
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                let cat = targetCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Normal" : targetCategory
                let summary = ExportImportService.importIntoDatabase(
                    database: viewModel.database,
                    format: format,
                    text: text,
                    puzzle: targetPuzzle.rawValue,
                    category: cat
                )
                importSummary = summary
                showSummaryAlert = true
                viewModel.reloadAllData()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
