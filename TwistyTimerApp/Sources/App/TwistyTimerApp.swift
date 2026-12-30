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
            db = try! DatabaseManager(path: ":memory:")
        }
        _settings = State(initialValue: loadedSettings)
        _viewModel = State(initialValue: AppViewModel(database: db, settings: loadedSettings))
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
            RootContainerView(viewModel: viewModel, settings: settings)
                .preferredColorScheme(preferredScheme)
        }
    }
}
