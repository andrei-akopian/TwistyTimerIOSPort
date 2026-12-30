import SwiftUI
import TwistyTimerCore

@main
struct TwistyTimerApp: App {
    @State private var settings: AppSettings
    @State private var viewModel: AppViewModel

    init() {
        let loadedSettings = AppSettings()
        let db: DatabaseManager
        do {
            let url = try DatabaseManager.defaultDatabaseURL()
            db = try DatabaseManager(path: url.path)
        } catch {
            // Fallback to in-memory database only if filesystem fails unexpectedly
            db = try! DatabaseManager(path: ":memory:")
        }
        _settings = State(initialValue: loadedSettings)
        _viewModel = State(initialValue: AppViewModel(database: db, settings: loadedSettings))
    }

    var body: some Scene {
        WindowGroup {
            RootContainerView(viewModel: viewModel, settings: settings)
                .preferredColorScheme(settings.activeTheme.isDarkerTheme ? .dark : nil)
        }
    }
}
