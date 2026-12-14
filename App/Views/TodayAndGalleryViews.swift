import SwiftUI
import UIKit

struct TodayView: View {
    @EnvironmentObject private var vm: AppViewModel
    @ObservedObject private var loc = LocalizationManager.shared
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerBanner

                if let item = vm.todayItem {
                    heroCard(for: item)
                    actionPanel(for: item)
                    storyCard(for: item)
                } else if vm.isLoadingToday {
                    loadingCard
                } else {
                    emptyFallbackCard
                }
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 28 : 16)
            .padding(.vertical, 16)
            .frame(maxWidth: 1080)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(loc.t("NavToday"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await vm.refreshToday() }
                } label: {
                    if vm.isLoadingToday {
                        ProgressView()
                    } else {
                        Label(loc.t("BtnRefresh"), systemImage: "arrow.clockwise")
                    }
                }
                .disabled(vm.isLoadingToday)
            }
        }
    }

    private var headerBanner: some View {
        HStack(spacing: 12) {
            Image("BrandLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(loc.t("TodayHeader"))
                    .font(.headline)
                Text(loc.t("TodaySubtitle"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private func heroCard(for item: WallpaperItem) -> some View {
        let heroAspect: CGFloat = horizontalSizeClass == .regular ? (16.0 / 10.0) : (10.0 / 14.2)

        return ZStack(alignment: .bottomLeading) {
            Group {
                if let img = vm.todayImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                } else {
                    CachedWallpaperThumbnail(item: item, prefer4K: vm.settings.canvasMode.prefers4KMaster)
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(heroAspect, contentMode: .fit)
            .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.18), .black.opacity(0.76)],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    badgePill(icon: "calendar", text: item.date)
                    badgePill(icon: "globe.asia.australia.fill", text: item.region)
                    badgePill(icon: "aspectratio", text: loc.t(vm.settings.canvasMode.titleKey()))
                    Spacer()
                    Button {
                        vm.toggleFavorite(item)
                    } label: {
                        Image(systemName: item.isFavorite ? "heart.fill" : "heart")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(item.isFavorite ? Color.pink : Color.white)
                            .padding(10)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .accessibilityLabel("Favorite")
                }

                Text(item.displayTitle(language: vm.settings.language, fallback: loc.t("DefaultTitle")))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
            .padding(18)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 14, y: 6)
        .onTapGesture {
            vm.studioItem = item
        }
    }

    private func actionPanel(for item: WallpaperItem) -> some View {
        HStack(spacing: 12) {
            Button {
                vm.studioItem = item
            } label: {
                Label(loc.t("BtnOpenStudio"), systemImage: "slider.horizontal.below.rectangle")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 14))

            Button {
                Task { await vm.quickSave(item) }
            } label: {
                if vm.isSavingQuick {
                    ProgressView()
                        .frame(width: 24, height: 24)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                } else {
                    Label(loc.t("BtnQuickSave"), systemImage: "square.and.arrow.down")
                        .font(.subheadline.weight(.semibold))
                        .padding(.vertical, 14)
                        .padding(.horizontal, 14)
                }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            .disabled(vm.isSavingQuick)
        }
    }

    private func storyCard(for item: WallpaperItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            let copyrightText = item.displayCopyright(language: vm.settings.language)
            if !copyrightText.isEmpty {
                Text(copyrightText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let url = URL(string: item.copyrightLink),
               let scheme = url.scheme?.lowercased(),
               scheme == "https" || scheme == "http" {
                Link(destination: url) {
                    HStack(spacing: 6) {
                        Image(systemName: "safari")
                        Text(loc.t("BtnViewStory"))
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                    .font(.subheadline.weight(.semibold))
                }
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private var loadingCard: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
            Text(loc.t("LoadingWallpaper"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private var emptyFallbackCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "icloud.and.arrow.down")
                .font(.system(size: 40))
                .foregroundStyle(Color.accentColor)
            Text(loc.t("LoadingWallpaper"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                Task { await vm.refreshToday() }
            } label: {
                Label(loc.t("BtnRefresh"), systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 64)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private func badgePill(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
            Text(text)
                .font(.caption.weight(.medium))
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(.ultraThinMaterial, in: Capsule())
    }
}

struct GalleryView: View {
    @EnvironmentObject private var vm: AppViewModel
    @ObservedObject private var loc = LocalizationManager.shared
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let containerWidth: CGFloat

    private var gridColumns: [GridItem] {
        let count: Int
        if horizontalSizeClass == .regular {
            count = containerWidth > 1050 ? 4 : 3
        } else {
            count = 2
        }
        return Array(repeating: GridItem(.flexible(), spacing: 14), count: count)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("", selection: $vm.showFavoritesOnly) {
                    Text(loc.t("FilterAll")).tag(false)
                    Text(loc.t("FilterFavorites")).tag(true)
                }
                .pickerStyle(.segmented)

                batchDownloadBar

                if vm.filteredCatalog.isEmpty {
                    emptyStateView
                } else {
                    LazyVGrid(columns: gridColumns, spacing: 14) {
                        ForEach(vm.filteredCatalog) { item in
                            GalleryCardView(
                                item: item,
                                language: vm.settings.language,
                                fallbackTitle: loc.t("DefaultTitle"),
                                onOpenStudio: { vm.studioItem = item },
                                onToggleFavorite: { vm.toggleFavorite(item) }
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 24 : 16)
            .padding(.vertical, 14)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(loc.t("GalleryHeader"))
    }

    private var batchDownloadBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                batchButton(days: 3, key: "BtnFetchPast3")
                batchButton(days: 7, key: "BtnFetchPast7")
                batchButton(days: 14, key: "BtnFetchPast14")

                if vm.isFetchingBatch {
                    ProgressView()
                        .padding(.leading, 6)
                }
            }
        }
    }

    private func batchButton(days: Int, key: String) -> some View {
        Button {
            Task { await vm.fetchPastDays(days) }
        } label: {
            Label(loc.t(key), systemImage: "icloud.and.arrow.down")
                .font(.footnote.weight(.semibold))
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .disabled(vm.isFetchingBatch)
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: vm.showFavoritesOnly ? "heart.slash" : "photo.stack")
                .font(.system(size: 42))
                .foregroundStyle(.secondary)
            Text(loc.t("GalleryEmptyTitle"))
                .font(.headline)
            Text(loc.t("GalleryEmptyDesc"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 72)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }
}

private struct GalleryCardView: View {
    let item: WallpaperItem
    let language: String
    let fallbackTitle: String
    let onOpenStudio: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CachedWallpaperThumbnail(item: item, prefer4K: false)
                .frame(maxWidth: .infinity)
                .aspectRatio(0.72, contentMode: .fit)
                .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.75)],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.date)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(.ultraThinMaterial, in: Capsule())
                    Spacer()
                    Button(action: onToggleFavorite) {
                        Image(systemName: item.isFavorite ? "heart.fill" : "heart")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(item.isFavorite ? Color.pink : Color.white)
                            .padding(7)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }
                Spacer()
                Text(item.displayTitle(language: language, fallback: fallbackTitle))
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onTapGesture(perform: onOpenStudio)
    }
}

struct CachedWallpaperThumbnail: View {
    let item: WallpaperItem
    let prefer4K: Bool

    @State private var loadedImage: UIImage?
    @State private var failed = false

    var body: some View {
        ZStack {
            if let img = loadedImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else if failed {
                Color(uiColor: .tertiarySystemFill)
                    .overlay {
                        Image(systemName: "photo")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
            } else {
                Color(uiColor: .secondarySystemFill)
                    .overlay {
                        ProgressView()
                    }
            }
        }
        .task(id: "\(item.id)_\(prefer4K)") {
            failed = false
            do {
                loadedImage = try await SharedBingService.shared.loadOrDownloadImage(
                    for: item,
                    prefer4K: prefer4K
                )
            } catch {
                failed = true
            }
        }
    }
}
