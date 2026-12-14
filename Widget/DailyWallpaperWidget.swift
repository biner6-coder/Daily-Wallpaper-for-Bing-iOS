import SwiftUI
import UIKit
import WidgetKit

struct DailyWallpaperEntry: TimelineEntry {
    let date: Date
    let title: String
    let dateLabel: String
    let image: UIImage?
}

struct DailyWallpaperTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyWallpaperEntry {
        DailyWallpaperEntry(
            date: Date(),
            title: LocalizationManager.shared.t("DefaultTitle"),
            dateLabel: Self.todayDateString(),
            image: nil
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyWallpaperEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        Task {
            let entry = await loadCurrentEntry()
            completion(entry)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyWallpaperEntry>) -> Void) {
        Task {
            let entry = await loadCurrentEntry()
            let nextRefresh = Calendar.current.date(byAdding: .hour, value: 4, to: Date())
                ?? Date().addingTimeInterval(14_400)
            completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
        }
    }

    private func loadCurrentEntry() async -> DailyWallpaperEntry {
        let settings = SharedStorage.loadSettings()
        LocalizationManager.shared.apply(language: settings.language)
        let fallbackTitle = LocalizationManager.shared.t("DefaultTitle")

        do {
            let item = try await SharedBingService.shared.fetchToday(
                region: settings.region,
                uiLanguage: settings.language
            )
            let rawImg = try await SharedBingService.shared.loadOrDownloadImage(for: item, prefer4K: false)
            let compactImg = Self.downsampleForWidget(rawImg, maxDimension: 900)
            return DailyWallpaperEntry(
                date: Date(),
                title: item.displayTitle(language: settings.language, fallback: fallbackTitle),
                dateLabel: item.date,
                image: compactImg
            )
        } catch {
            if let cached = SharedStorage.loadCatalog().first {
                let cachedImg = try? await SharedBingService.shared.loadOrDownloadImage(for: cached, prefer4K: false)
                return DailyWallpaperEntry(
                    date: Date(),
                    title: cached.displayTitle(language: settings.language, fallback: fallbackTitle),
                    dateLabel: cached.date,
                    image: cachedImg.map { Self.downsampleForWidget($0, maxDimension: 900) }
                )
            }
            return DailyWallpaperEntry(
                date: Date(),
                title: fallbackTitle,
                dateLabel: Self.todayDateString(),
                image: nil
            )
        }
    }

    private static func downsampleForWidget(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension, maxSide > 0 else { return image }
        let ratio = maxDimension / maxSide
        let target = CGSize(width: round(size.width * ratio), height: round(size.height * ratio))
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1.0
        fmt.opaque = true
        return UIGraphicsImageRenderer(size: target, format: fmt).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    private static func todayDateString() -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }
}

struct DailyWallpaperWidgetEntryView: View {
    let entry: DailyWallpaperEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.dateLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.black.opacity(0.42), in: Capsule())
                Spacer()
            }

            Spacer()

            Text(entry.title)
                .font(family == .systemSmall ? .caption.weight(.bold) : .subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(family == .systemSmall ? 2 : 2)
                .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
        }
        .padding(14)
        .containerBackground(for: .widget) {
            ZStack {
                if let uiImage = entry.image {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    LinearGradient(
                        colors: [
                            Color(red: 0.03, green: 0.38, blue: 0.64),
                            Color(red: 0.05, green: 0.16, blue: 0.34)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }

                LinearGradient(
                    colors: [.black.opacity(0.12), .clear, .black.opacity(0.72)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
    }
}

struct DailyWallpaperWidget: Widget {
    let kind: String = "DailyWallpaperWidget"

    var body: some WidgetConfiguration {
        let settings = SharedStorage.loadSettings()
        LocalizationManager.shared.apply(language: settings.language)

        return StaticConfiguration(kind: kind, provider: DailyWallpaperTimelineProvider()) { entry in
            DailyWallpaperWidgetEntryView(entry: entry)
        }
        .configurationDisplayName(LocalizationManager.shared.t("WidgetDisplayName"))
        .description(LocalizationManager.shared.t("WidgetDescription"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

@main
struct DailyWallpaperWidgetBundle: WidgetBundle {
    var body: some Widget {
        DailyWallpaperWidget()
    }
}
