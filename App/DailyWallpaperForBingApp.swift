import SwiftUI

@main
struct DailyWallpaperForBingApp: App {
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            AdaptiveRootView()
                .environmentObject(viewModel)
                .preferredColorScheme(viewModel.preferredColorScheme)
        }
    }
}
