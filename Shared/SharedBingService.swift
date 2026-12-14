import Foundation
import UIKit

enum SharedStorage {
    static var userDefaults: UserDefaults {
        UserDefaults(suiteName: AppInfo.sharedSuiteName) ?? .standard
    }

    static var appSupportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("DailyWallpaperForBing", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var imageCacheDir: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("WallpaperImageCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var settingsURL: URL { appSupportDir.appendingPathComponent("settings.json") }
    static var catalogURL: URL { appSupportDir.appendingPathComponent("catalog.json") }

    static func loadSettings() -> AppSettings {
        if let data = try? Data(contentsOf: settingsURL),
           var decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            decoded.normalize()
            return decoded
        }
        var def = AppSettings()
        def.normalize()
        saveSettings(def)
        return def
    }

    static func saveSettings(_ settings: AppSettings) {
        var copy = settings
        copy.normalize()
        if let data = try? JSONEncoder().encode(copy) {
            try? data.write(to: settingsURL, options: .atomic)
        }
        userDefaults.set(copy.region, forKey: "preferred_region")
        userDefaults.set(copy.language, forKey: "preferred_language")
    }

    static func loadCatalog() -> [WallpaperItem] {
        guard let data = try? Data(contentsOf: catalogURL),
              let list = try? JSONDecoder().decode([WallpaperItem].self, from: data) else {
            return []
        }
        return list.sorted { $0.date > $1.date }
    }

    static func saveCatalog(_ items: [WallpaperItem]) {
        let sorted = items.sorted { $0.date > $1.date }
        if let data = try? JSONEncoder().encode(sorted) {
            try? data.write(to: catalogURL, options: .atomic)
        }
    }

    static func upsertCatalog(_ newItems: [WallpaperItem]) -> [WallpaperItem] {
        var current = loadCatalog()
        for incoming in newItems {
            if let idx = current.firstIndex(where: { $0.id == incoming.id || ($0.date == incoming.date && $0.region == incoming.region) }) {
                var merged = incoming
                merged.isFavorite = current[idx].isFavorite || incoming.isFavorite
                if merged.cachedPortraitName == nil { merged.cachedPortraitName = current[idx].cachedPortraitName }
                if merged.cached4KName == nil { merged.cached4KName = current[idx].cached4KName }
                current[idx] = merged
            } else {
                current.append(incoming)
            }
        }
        let sorted = current.sorted { $0.date > $1.date }
        saveCatalog(sorted)
        return sorted
    }

    static func cleanExpiredCache(retentionDays: Int, today: Date = Date()) -> Int64 {
        let catalog = loadCatalog()
        let protectedNames: Set<String> = Set(
            catalog.filter { $0.isFavorite }.flatMap { item in
                [
                    item.cachedPortraitName,
                    item.cached4KName,
                    "\(item.date)_\(item.region)_Portrait.jpg",
                    "\(item.date)_\(item.region)_4K.jpg"
                ].compactMap { $0 }
            }
        )

        let cal = Calendar.current
        let cutoff = cal.date(byAdding: .day, value: -max(1, retentionDays - 1), to: cal.startOfDay(for: today)) ?? today
        guard let files = try? FileManager.default.contentsOfDirectory(at: imageCacheDir, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]) else {
            return 0
        }

        var freed: Int64 = 0
        for fileURL in files {
            if protectedNames.contains(fileURL.lastPathComponent) { continue }
            let vals = try? fileURL.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            let modDate = vals?.contentModificationDate ?? today
            let size = Int64(vals?.fileSize ?? 0)
            if modDate < cutoff {
                if (try? FileManager.default.removeItem(at: fileURL)) != nil {
                    freed += size
                }
            }
        }
        return freed
    }
}

final class SharedBingService {
    static let shared = SharedBingService()
    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpShouldSetCookies = false
        cfg.httpCookieAcceptPolicy = .never
        cfg.timeoutIntervalForRequest = 25
        cfg.timeoutIntervalForResource = 60
        cfg.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
        ]
        self.session = URLSession(configuration: cfg)
    }

    func fetchToday(region: String, uiLanguage: String) async throws -> WallpaperItem {
        let list = try await fetchRecent(region: region, count: 1, includeToday: true, uiLanguage: uiLanguage)
        guard let first = list.first else {
            throw URLError(.badServerResponse)
        }
        return first
    }

    func fetchRecent(region: String, count: Int, includeToday: Bool, uiLanguage: String?) async throws -> [WallpaperItem] {
        let cleanRegion = region.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "zh-CN" : region.trimmingCharacters(in: .whitespacesAndNewlines)
        let desiredTotal = min(max(count + (includeToday ? 0 : 1), 1), 16)

        let firstN = min(8, desiredTotal)
        var collected = try await fetchBatch(region: cleanRegion, idx: 0, n: firstN)

        if desiredTotal > 8 {
            if let second = try? await fetchBatch(region: cleanRegion, idx: 7, n: 8) {
                for item in second where !collected.contains(where: { $0.date == item.date }) {
                    collected.append(item)
                }
            }
        }

        let sliced: [WallpaperItem]
        if !includeToday && collected.count > 1 {
            sliced = Array(collected.dropFirst().prefix(max(1, count)))
        } else {
            sliced = Array(collected.prefix(max(1, count)))
        }

        if let lang = uiLanguage, !lang.isEmpty, !sliced.isEmpty {
            return await localizeCaptions(items: sliced, uiLanguage: lang)
        }
        return sliced
    }

    func loadOrDownloadImage(for item: WallpaperItem, prefer4K: Bool) async throws -> UIImage {
        let tag = prefer4K ? "4K" : "Portrait"
        let cacheKey = "\(item.date)_\(item.region)_\(tag).jpg"
        let localURL = SharedStorage.imageCacheDir.appendingPathComponent(cacheKey)

        if let existingData = try? Data(contentsOf: localURL),
           Self.isValidImageData(existingData),
           let img = UIImage(data: existingData) {
            return img
        }

        let primaryURL = prefer4K ? item.url4K : item.urlPortrait
        let candidates = prefer4K
            ? [primaryURL, Self.swapHost(primaryURL), item.url1080P]
            : [primaryURL, Self.swapHost(primaryURL), item.url1080P]

        var lastError: Error?
        for urlStr in candidates where !urlStr.isEmpty {
            guard let url = URL(string: urlStr) else { continue }
            do {
                let (data, resp) = try await session.data(from: url)
                if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                    throw URLError(.badServerResponse)
                }
                guard Self.isValidImageData(data), let decoded = UIImage(data: data) else {
                    throw URLError(.cannotDecodeContentData)
                }
                try? data.write(to: localURL, options: .atomic)
                return decoded
            } catch {
                lastError = error
            }
        }
        throw lastError ?? URLError(.cannotLoadFromNetwork)
    }

    func localizeCaptions(items: [WallpaperItem], uiLanguage: String) async -> [WallpaperItem] {
        var result = items
        guard !result.isEmpty else { return result }

        if uiLanguage.caseInsensitiveCompare("zh-TW") == .orderedSame {
            if result.contains(where: { !ChineseConverter.containsChinese($0.title) && !ChineseConverter.containsChinese($0.copyright) }) {
                await matchCaptions(for: &result, candidateMarkets: ["zh-CN"])
            }
            for i in result.indices {
                result[i].title = ChineseConverter.toTraditional(result[i].title)
                result[i].copyright = ChineseConverter.toTraditional(result[i].copyright)
            }
            return result
        }

        if uiLanguage.caseInsensitiveCompare("zh-CN") == .orderedSame {
            if result.contains(where: { !ChineseConverter.containsChinese($0.title) }) {
                await matchCaptions(for: &result, candidateMarkets: ["zh-CN"])
            }
            return result
        }

        if uiLanguage.caseInsensitiveCompare("en-US") == .orderedSame {
            if result.contains(where: { ChineseConverter.containsCjkOrKanaOrHangul($0.title) || ChineseConverter.containsCjkOrKanaOrHangul($0.copyright) }) {
                await matchCaptions(for: &result, candidateMarkets: ["en-US", "en-GB", "en-CA", "en-WW"])
            }
            for i in result.indices {
                if ChineseConverter.containsCjkOrKanaOrHangul(result[i].title) || ChineseConverter.containsCjkOrKanaOrHangul(result[i].copyright) {
                    applyAsciiFallback(&result[i])
                }
            }
            return result
        }

        if uiLanguage.caseInsensitiveCompare("ja-JP") == .orderedSame {
            if result.contains(where: { $0.region.caseInsensitiveCompare("ja-JP") != .orderedSame }) {
                await matchCaptions(for: &result, candidateMarkets: ["ja-JP", "en-US", "en-GB"])
            }
            return result
        }

        if uiLanguage.caseInsensitiveCompare("ko-KR") == .orderedSame {
            if result.contains(where: { ChineseConverter.containsChinese($0.title) || ChineseConverter.containsChinese($0.copyright) }) {
                await matchCaptions(for: &result, candidateMarkets: ["ko-KR", "en-US", "en-GB"])
                for i in result.indices {
                    if ChineseConverter.containsChinese(result[i].title) || ChineseConverter.containsChinese(result[i].copyright) {
                        applyAsciiFallback(&result[i])
                    }
                }
            }
            return result
        }

        return result
    }

    private func matchCaptions(for items: inout [WallpaperItem], candidateMarkets: [String]) async {
        for market in candidateMarkets {
            guard let feed = try? await fetchBatch(region: market, idx: 0, n: 8) else { continue }
            for i in items.indices {
                guard let key = items[i].extractAssetKey() else { continue }
                if let matched = feed.first(where: { $0.extractAssetKey()?.caseInsensitiveCompare(key) == .orderedSame }) {
                    items[i].title = matched.title
                    items[i].copyright = matched.copyright
                    if !matched.copyrightLink.isEmpty {
                        items[i].copyrightLink = matched.copyrightLink
                    }
                }
            }
            if market.lowercased().hasPrefix("en") {
                let clean = items.allSatisfy { !ChineseConverter.containsCjkOrKanaOrHangul($0.title) && !ChineseConverter.containsCjkOrKanaOrHangul($0.copyright) }
                if clean { break }
            } else {
                break
            }
        }
    }

    private func applyAsciiFallback(_ item: inout WallpaperItem) {
        var readable = "Daily Landscape"
        if let key = item.extractAssetKey(), key.lowercased().hasPrefix("ohr.") {
            let raw = String(key.dropFirst(4))
            var spaced = ""
            var prevUpper = false
            for (idx, ch) in raw.enumerated() {
                if idx > 0 && ch.isUppercase && !prevUpper { spaced.append(" ") }
                spaced.append(ch)
                prevUpper = ch.isUppercase
            }
            if !spaced.isEmpty { readable = spaced }
        }
        item.title = readable
        if let copyIdx = item.copyright.firstIndex(of: "©") {
            let credit = item.copyright[copyIdx...].trimmingCharacters(in: CharacterSet(charactersIn: ")） "))
            item.copyright = "\(readable) (\(credit))"
        } else {
            item.copyright = "\(readable) (© Bing)"
        }
    }

    private func fetchBatch(region: String, idx: Int, n: Int) async throws -> [WallpaperItem] {
        let endpoints = Self.candidateEndpoints(region: region, idx: idx, n: n)
        var lastErr: Error?
        for (host, urlStr) in endpoints {
            guard let url = URL(string: urlStr) else { continue }
            var req = URLRequest(url: url)
            let acceptLang = region.caseInsensitiveCompare("en-WW") == .orderedSame ? "en-US,en;q=0.9" : "\(region),en;q=0.8"
            req.setValue(acceptLang, forHTTPHeaderField: "Accept-Language")
            req.setValue("_EDGE_S=mkt=\(region)&ui=\(region); _EDGE_V=1", forHTTPHeaderField: "Cookie")
            do {
                let (data, resp) = try await session.data(for: req)
                if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                    throw URLError(.badServerResponse)
                }
                let parsed = Self.parseArchiveJSON(data: data, baseHost: host, region: region)
                if !parsed.isEmpty { return parsed }
            } catch {
                lastErr = error
            }
        }
        throw lastErr ?? URLError(.cannotConnectToHost)
    }

    static func parseArchiveJSON(data: Data, baseHost: String, region: String) -> [WallpaperItem] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let images = root["images"] as? [[String: Any]] else {
            return []
        }

        let cleanHost = baseHost.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let inFmt = DateFormatter()
        inFmt.locale = Locale(identifier: "en_US_POSIX")
        inFmt.dateFormat = "yyyyMMdd"

        let outFmt = DateFormatter()
        outFmt.locale = Locale(identifier: "en_US_POSIX")
        outFmt.dateFormat = "yyyy-MM-dd"

        var results: [WallpaperItem] = []

        for img in images {
            let urlBase = (img["urlbase"] as? String) ?? ""
            let rawUrl = (img["url"] as? String) ?? ""
            if urlBase.isEmpty && rawUrl.isEmpty { continue }

            let endRaw = (img["enddate"] as? String) ?? ""
            let formattedDate = inFmt.date(from: endRaw).map { outFmt.string(from: $0) } ?? outFmt.string(from: Date())
            if results.contains(where: { $0.date == formattedDate }) { continue }

            var title = ((img["title"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let copyright = ((img["copyright"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            var copyrightLink = ((img["copyrightlink"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            if (title.isEmpty || title.caseInsensitiveCompare("Info") == .orderedSame) && !copyright.isEmpty {
                title = extractHeadline(from: copyright)
            }
            if copyrightLink.hasPrefix("/") {
                copyrightLink = cleanHost + copyrightLink
            }

            let urlPortrait: String
            let url1080P: String
            let url4K: String
            if !urlBase.isEmpty {
                let prefix = urlBase.lowercased().hasPrefix("http")
                    ? urlBase
                    : cleanHost + (urlBase.hasPrefix("/") ? urlBase : "/" + urlBase)
                urlPortrait = "\(prefix)_1080x1920.jpg"
                url1080P = "\(prefix)_1920x1080.jpg"
                url4K = "\(prefix)_UHD.jpg"
            } else {
                let full = rawUrl.lowercased().hasPrefix("http")
                    ? rawUrl
                    : cleanHost + (rawUrl.hasPrefix("/") ? rawUrl : "/" + rawUrl)
                urlPortrait = full
                url1080P = full
                url4K = full
            }

            results.append(WallpaperItem(
                id: "\(formattedDate)_\(region)",
                date: formattedDate,
                title: title,
                copyright: copyright,
                copyrightLink: copyrightLink,
                region: region,
                urlBase: urlBase,
                urlPortrait: urlPortrait,
                url1080P: url1080P,
                url4K: url4K
            ))
        }
        return results
    }

    static func extractHeadline(from copyright: String) -> String {
        let half = copyright.firstIndex(of: "(")
        let full = copyright.firstIndex(of: "（")
        let cut: String.Index?
        if let h = half, let f = full {
            cut = min(h, f)
        } else {
            cut = half ?? full
        }
        let raw = cut != nil ? String(copyright[..<cut!]) : copyright
        return raw.trimmingCharacters(in: CharacterSet(charactersIn: " ,，"))
    }

    static func isValidImageData(_ data: Data) -> Bool {
        guard data.count >= 4096 else { return false }
        let b = [UInt8](data.prefix(4))
        let isJpeg = b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF
        let isPng = b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47
        return isJpeg || isPng
    }

    private static func candidateEndpoints(region: String, idx: Int, n: Int) -> [(String, String)] {
        let enc = region.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? region
        if region.caseInsensitiveCompare("zh-CN") == .orderedSame {
            return [
                ("https://cn.bing.com", "https://cn.bing.com/HPImageArchive.aspx?format=js&idx=\(idx)&n=\(n)&mkt=\(enc)&setmkt=\(enc)&setlang=\(enc)&uhd=1&uhdwidth=3840&uhdheight=2160"),
                ("https://www.bing.com", "https://www.bing.com/HPImageArchive.aspx?format=js&idx=\(idx)&n=\(n)&mkt=\(enc)&setmkt=\(enc)&setlang=\(enc)&uhd=1&uhdwidth=3840&uhdheight=2160")
            ]
        }
        let enParam = region.lowercased().hasPrefix("en") ? "&ensearch=1" : ""
        return [
            ("https://www.bing.com", "https://www.bing.com/HPImageArchive.aspx?format=js&idx=\(idx)&n=\(n)&mkt=\(enc)&setmkt=\(enc)&setlang=\(enc)\(enParam)&uhd=1&uhdwidth=3840&uhdheight=2160"),
            ("https://cn.bing.com", "https://cn.bing.com/HPImageArchive.aspx?format=js&idx=\(idx)&n=\(n)&mkt=\(enc)&setmkt=\(enc)&setlang=\(enc)\(enParam)&uhd=1&uhdwidth=3840&uhdheight=2160"),
            ("https://global.bing.com", "https://global.bing.com/HPImageArchive.aspx?format=js&idx=\(idx)&n=\(n)&mkt=\(enc)&setmkt=\(enc)&setlang=\(enc)\(enParam)&uhd=1&uhdwidth=3840&uhdheight=2160")
        ]
    }

    static func swapHost(_ url: String) -> String {
        if url.hasPrefix("https://cn.bing.com/") {
            return "https://www.bing.com/" + url.dropFirst("https://cn.bing.com/".count)
        }
        if url.hasPrefix("https://www.bing.com/") {
            return "https://cn.bing.com/" + url.dropFirst("https://www.bing.com/".count)
        }
        return url
    }
}
