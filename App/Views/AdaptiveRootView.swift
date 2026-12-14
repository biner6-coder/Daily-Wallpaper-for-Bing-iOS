import SwiftUI
import UIKit

enum AppSection: String, CaseIterable, Identifiable {
    case today
    case gallery
    case automate
    case settings

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .today: return "NavToday"
        case .gallery: return "NavGallery"
        case .automate: return "NavAutomate"
        case .settings: return "NavSettings"
        }
    }

    var systemIcon: String {
        switch self {
        case .today: return "sparkles.rectangle.stack.fill"
        case .gallery: return "photo.on.rectangle.angled"
        case .automate: return "wand.and.stars"
        case .settings: return "gearshape.fill"
        }
    }
}

struct AdaptiveRootView: View {
    @EnvironmentObject private var vm: AppViewModel
    @ObservedObject private var loc = LocalizationManager.shared
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedSection: AppSection? = .today
    @State private var selectedTab: AppSection = .today

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                if horizontalSizeClass == .regular {
                    // Unfolded iPhone Duo (7.6" 14.2:10) & iPad multi-column layout
                    NavigationSplitView {
                        List(AppSection.allCases, selection: $selectedSection) { section in
                            Label(loc.t(section.titleKey), systemImage: section.systemIcon)
                                .tag(section)
                        }
                        .navigationTitle(AppInfo.displayName)
                    } detail: {
                        NavigationStack {
                            sectionDestination(for: selectedSection ?? .today, containerWidth: proxy.size.width)
                        }
                    }
                } else {
                    // Standard iPhone & Folded iPhone Duo (5.4" Cover Screen) bottom tab bar
                    TabView(selection: $selectedTab) {
                        ForEach(AppSection.allCases) { section in
                            NavigationStack {
                                sectionDestination(for: section, containerWidth: proxy.size.width)
                            }
                            .tabItem {
                                Label(loc.t(section.titleKey), systemImage: section.systemIcon)
                            }
                            .tag(section)
                        }
                    }
                }

                if let toast = vm.toastMessage {
                    toastBanner(toast)
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(10)
                }
            }
            .onAppear {
                vm.detectCanvasIfNeeded(
                    isPadIdiom: UIDevice.current.userInterfaceIdiom == .pad,
                    widthPts: proxy.size.width,
                    heightPts: proxy.size.height
                )
            }
            .onChange(of: proxy.size) { _, newSize in
                vm.detectCanvasIfNeeded(
                    isPadIdiom: UIDevice.current.userInterfaceIdiom == .pad,
                    widthPts: newSize.width,
                    heightPts: newSize.height
                )
            }
            .task {
                if vm.todayImage == nil {
                    await vm.refreshToday()
                }
            }
            .onChange(of: selectedSection) { _, newValue in
                if let val = newValue {
                    selectedTab = val
                }
            }
            .onChange(of: selectedTab) { _, newValue in
                selectedSection = newValue
            }
            .sheet(item: $vm.studioItem) { item in
                WallpaperStudioSheet(
                    item: item,
                    initialCanvas: vm.settings.canvasMode,
                    onSaved: {
                        vm.showToast(loc.t("SavedSuccessMsg"))
                    }
                )
                .environmentObject(vm)
            }
        }
    }

    @ViewBuilder
    private func sectionDestination(for section: AppSection, containerWidth: CGFloat) -> some View {
        switch section {
        case .today:
            TodayView()
        case .gallery:
            GalleryView(containerWidth: containerWidth)
        case .automate:
            ShortcutsGuideView()
        case .settings:
            SettingsView()
        }
    }

    private func toastBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.white)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .background(
            Capsule(style: .continuous)
                .fill(Color.accentColor.gradient)
                .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
        )
        .padding(.horizontal, 20)
    }
}
