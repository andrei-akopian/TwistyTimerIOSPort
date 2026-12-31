import SwiftUI
import TwistyTimerCore

@main
struct TwistyTimerApp: App {
    @State private var settings: AppSettings
    @State private var viewModel: AppViewModel?
    @State private var databaseError: String?

    init() {
        let loadedSettings = AppSettings()
        _settings = State(initialValue: loadedSettings)

        do {
            let url = try DatabaseManager.defaultDatabaseURL()
            let db = try DatabaseManager(path: url.path)
            _viewModel = State(initialValue: AppViewModel(database: db, settings: loadedSettings))
            _databaseError = State(initialValue: nil)
        } catch {
            _viewModel = State(initialValue: nil)
            _databaseError = State(initialValue: error.localizedDescription)
        }
    }

    private var preferredScheme: ColorScheme? {
        let theme = settings.activeTheme
        if theme.isSystemAdaptive {
            return nil
        }
        return theme.isLightTheme ? .light : .dark
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let viewModel {
                    RootContainerView(viewModel: viewModel, settings: settings)
                } else {
                    DatabaseUnavailableView(
                        message: databaseError ?? "The solve database could not be opened.",
                        retry: openPersistentDatabase
                    )
                }
            }
                .preferredColorScheme(preferredScheme)
        }
    }

    private func openPersistentDatabase() {
        do {
            let url = try DatabaseManager.defaultDatabaseURL()
            let db = try DatabaseManager(path: url.path)
            viewModel = AppViewModel(database: db, settings: settings)
            databaseError = nil
        } catch {
            databaseError = error.localizedDescription
        }
    }
}

private struct DatabaseUnavailableView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "externaldrive.badge.exclamationmark")
                .font(.system(size: 42))
                .foregroundStyle(.secondary)
            Text("Solve Storage Unavailable")
                .font(.title2.weight(.semibold))
            Text("The persistent database could not be opened. Solves are not being saved; the app will not switch to temporary storage.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.tertiary)
                .textSelection(.enabled)
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}
