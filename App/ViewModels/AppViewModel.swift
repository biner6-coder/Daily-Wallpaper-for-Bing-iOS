import Foundation
import SwiftUI
import UIKit
import WidgetKit

@MainActor
final class AppViewModel: ObservableObject {
    @Published var settings: AppSettings
    @Published var todayItem: WallpaperItem?
    @Published var todayImage: UIImage?
    @Published var catalog: [WallpaperItem] = []
    @Published var showFavoritesOnly: Bool = false
    @Published var isLoadingToday: Bool = false
    @Published var isFetchingBatch: Bool = false
    @Published var isSavingQuick: Bool = false
    @Published var toastMessage: String?
    @Published var studioItem: WallpaperItem?

    let loc = LocalizationManager.shared

    init() {
        let loaded = SharedStorage.loadSettings()
        self.settings = loaded
        self.loc.apply(language: loaded.language)
        let savedCatalog = SharedStorage.loadCatalog()
        self.catalog = savedCatalog
        self.todayItem = savedCatalog.first(where: { $0.region == loaded.region }) ?? savedCatalog.first

        if loaded.autoCleanupEnabled {
            _ = SharedStorage.cleanExpiredCache(retentionDays: loaded.retentionDays)
        }
    }

    var filteredCatalog: [WallpaperItem] {
        if showFavoritesOnly {
            return catalog.filter { $0.isFavorite }
        }
        return catalog
    }

    var preferredColorScheme: ColorScheme? {
        switch settings.theme {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    func detectCanvasIfNeeded(isPadIdiom: Bool, widthPts: CGFloat, heightPts: CGFloat) {
        guard !settings.canvasModeInitialized, widthPts > 100, heightPts > 100 else { return }
        let detected = IosDeviceCanvasMode.detectDefault(
            isPadIdiom: isPadIdiom,
            widthPts: widthPts,
            heightPts: heightPts
        )
        settings.canvasMode = detected
        settings.canvasModeInitialized = true
        SharedStorage.saveSettings(settings)
    }

    func refreshToday() async {
        guard !isLoadingToday else { return }
        isLoadingToday = true
        defer { isLoadingToday = false }

        do {
            let fetched = try await SharedBingService.shared.fetchToday(
                region: settings.region,
                uiLanguage: settings.language
            )
            let updatedCatalog = SharedStorage.upsertCatalog([fetched])
            self.catalog = updatedCatalog
            let mergedToday = updatedCatalog.first(where: { $0.id == fetched.id }) ?? fetched
            self.todayItem = mergedToday

            let prefer4K = settings.canvasMode.prefers4KMaster
            let img = try await SharedBingService.shared.loadOrDownloadImage(for: mergedToday, prefer4K: prefer4K)
            self.todayImage = img
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            // Fall back to cached image if offline
            if let existing = todayItem, todayImage == nil {
                todayImage = try? await SharedBingService.shared.loadOrDownloadImage(
                    for: existing,
                    prefer4K: settings.canvasMode.prefers4KMaster
                )
            }
        }
    }

    func fetchPastDays(_ days: Int) async {
        guard !isFetchingBatch else { return }
        isFetchingBatch = true
        defer { isFetchingBatch = false }

        do {
            let items = try await SharedBingService.shared.fetchRecent(
                region: settings.region,
                count: days,
                includeToday: true,
                uiLanguage: settings.language
            )
            let merged = SharedStorage.upsertCatalog(items)
            self.catalog = merged
            if todayItem == nil, let first = merged.first {
                todayItem = first
            }

            // Pre-warm portrait thumbnails for smooth gallery scrolling
            for item in items.prefix(6) {
                _ = try? await SharedBingService.shared.loadOrDownloadImage(for: item, prefer4K: false)
            }
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func quickSave(_ item: WallpaperItem) async {
        guard !isSavingQuick else { return }
        isSavingQuick = true
        defer { isSavingQuick = false }

        do {
            let mode = settings.canvasMode
            let master = try await SharedBingService.shared.loadOrDownloadImage(
                for: item,
                prefer4K: mode.prefers4KMaster
            )
            let rendered = ImageStudioProcessor.renderWallpaper(
                source: master,
                adjustments: StudioAdjustments(canvasMode: mode),
                maxPreviewDimension: nil
            )
            try await PhotoLibrarySaver.saveImageToPhotos(rendered)
            showToast(loc.t("SavedSuccessMsg"))
        } catch {
            showToast(error.localizedDescription)
        }
    }

    func toggleFavorite(_ item: WallpaperItem) {
        guard let idx = catalog.firstIndex(where: { $0.id == item.id }) else {
            var copy = item
            copy.isFavorite.toggle()
            catalog = SharedStorage.upsertCatalog([copy])
            if todayItem?.id == copy.id { todayItem = copy }
            return
        }
        catalog[idx].isFavorite.toggle()
        let updated = catalog[idx]
        SharedStorage.saveCatalog(catalog)
        if todayItem?.id == updated.id {
            todayItem = updated
        }
    }

    func updateLanguage(_ code: String) {
        guard settings.language != code else { return }
        settings.language = code
        loc.apply(language: code)
        SharedStorage.saveSettings(settings)
        Task {
            if !catalog.isEmpty {
                let localized = await SharedBingService.shared.localizeCaptions(items: catalog, uiLanguage: code)
                self.catalog = SharedStorage.upsertCatalog(localized)
                if let currentToday = todayItem,
                   let match = self.catalog.first(where: { $0.id == currentToday.id }) {
                    self.todayItem = match
                }
            }
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    func updateTheme(_ mode: AppThemeMode) {
        settings.theme = mode
        SharedStorage.saveSettings(settings)
    }

    func updateRegion(_ regionCode: String) {
        guard settings.region != regionCode else { return }
        settings.region = regionCode
        SharedStorage.saveSettings(settings)
        todayImage = nil
        Task {
            await refreshToday()
        }
    }

    func updateDefaultCanvas(_ mode: IosDeviceCanvasMode) {
        settings.canvasMode = mode
        settings.canvasModeInitialized = true
        SharedStorage.saveSettings(settings)
        if let item = todayItem {
            Task {
                if let img = try? await SharedBingService.shared.loadOrDownloadImage(
                    for: item,
                    prefer4K: mode.prefers4KMaster
                ) {
                    self.todayImage = img
                }
            }
        }
    }

    func updateAutoCleanup(enabled: Bool, retentionDays: Int) {
        settings.autoCleanupEnabled = enabled
        settings.retentionDays = min(max(retentionDays, 3), 365)
        SharedStorage.saveSettings(settings)
    }

    func cleanCacheNow() {
        let freedBytes = SharedStorage.cleanExpiredCache(retentionDays: settings.retentionDays)
        let mb = Double(freedBytes) / (1024.0 * 1024.0)
        showToast(loc.f("CleanDoneFmt", mb))
    }

    func showToast(_ message: String) {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
            toastMessage = message
        }
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if toastMessage == message {
                withAnimation(.easeOut(duration: 0.25)) {
                    toastMessage = nil
                }
            }
        }
    }
}
