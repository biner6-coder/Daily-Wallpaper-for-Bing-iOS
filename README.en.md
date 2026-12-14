<div align="center">
  <img src="assets/logo.png" width="112" height="112" alt="Daily Wallpaper for Bing Logo" />
  <h1>Daily Wallpaper for Bing (iOS & iPadOS)</h1>
  <p>Native SwiftUI UHD Wallpaper Studio, Apple Shortcuts Automation & Home Screen Photo Widgets for <strong>iPhone, foldable iPhone Duo, and iPad</strong></p>
  <p>
    <a href="README.md">简体中文</a> · <strong>English</strong> · <a href="FRIEND_PACKAGING_GUIDE.md">📦 Xcode Signing & TestFlight Guide</a> · <a href="PRIVACY.md">🔒 Privacy Policy</a>
  </p>
</div>

> Developed with the assistance of **Google Antigravity**.

---

## Highlights

### 1. Four Hardware-Tailored Canvases (`iPhone`, `iPhone Duo` & `iPad`)
Automatically detects your display geometry and lets you export pixel-accurate UHD wallpapers for every screen state:
- **iPhone Portrait (`1290 × 2796`)** — `19.5:9` Super Retina XDR full-bleed portrait
- **`iPhone Duo` Cover (`1398 × 2034`)** — Tailored `~10:14.5` framing for the `5.4"` folded outer display
- **`iPhone Duo` Unfolded (`2670 × 1878`)** — Crisp `14.2:10` wide canvas rendered from the `4K UHD` master for the `7.6"` unfolded inner display, seamlessly transitioning between compact `TabView` and regular `NavigationSplitView`
- **`iPad` Full 4K UHD (`3840 × 2160`)** — Full `4K` resolution supporting portrait/landscape rotation, Split View, and Stage Manager

### 2. Live Lock / Home Screen Mockup & CoreImage Frosted-Glass Studio
Preview and fine-tune every wallpaper before saving to Photos:
- 1-tap toggle between **Clean Photo**, **iOS Lock Screen Mockup (`09:41` clock & controls)**, and **iOS Home Screen Mockup (icon grid & frosted Dock)**
- **Horizontal Subject Framing (`-100% ... +100%`)**, **Edge-Clamped CoreImage Gaussian Blur (`0 ... 28 px`)**, and **Contrast Dimming**

### 3. Native `App Intents` Action for Daily Auto-Wallpaper
Exposes **`Get Today's Featured Wallpaper`** directly to Apple **Shortcuts**, returning a device-tailored JPEG ready to plug into iOS's built-in **`Set Wallpaper Photo`** daily time-of-day automation.

### 4. `WidgetKit` Home Screen Photo Frame Widgets
Includes `DailyWallpaperWidgetExtension` supporting **Small, Medium, and Large** full-bleed daily photography widgets.

### 5. Multilingual & Privacy-First
- **5 UI Languages** (`简体中文`, `繁體中文`, `English`, `日本語`, `한국어`) with localized photo stories across **16 Bing regions**
- **Past 3 / 7 / 14 Days** batch download, **Favorites** (protected during automatic cache cleanup), and **System / Light / Dark** appearance
- **Zero third-party SDKs, zero tracking, zero ads** — cookie-free `URLSession`, write-only Photos permission (`NSPhotoLibraryAddUsageDescription`), and `ITSAppUsesNonExemptEncryption = false` pre-configured

---

## Building & Archiving (Zero Dependencies)

A ready-to-open **`DailyWallpaperForBing.xcodeproj`** is committed directly to the repository root:

1. Open `DailyWallpaperForBing.xcodeproj` in **Xcode 16+**
2. Select your Apple Developer **Team** under **Signing & Capabilities** for `DailyWallpaperForBing` and `DailyWallpaperWidgetExtension`
3. Choose **Any iOS Device (arm64)** → **Product → Archive** → **Distribute App → TestFlight & App Store** (or connect directly to **Xcode Cloud**)

---

## Disclaimer & License

Independent third-party application, not affiliated with, sponsored by, or endorsed by Microsoft Corporation or Apple Inc. Photographs remain copyright of Bing and their respective photographers for personal wallpaper use. Licensed under the [MIT License](LICENSE).
