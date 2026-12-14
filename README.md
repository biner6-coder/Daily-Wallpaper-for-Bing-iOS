<div align="center">
  <img src="assets/logo.png" width="112" height="112" alt="Daily Wallpaper for Bing Logo" />
  <h1>Daily Wallpaper for Bing (iOS & iPadOS)</h1>
  <p>面向 <strong>iPhone、折叠屏 iPhone Duo 与 iPad</strong> 的原生 SwiftUI 每日超清必应壁纸工坊、快捷指令自动化与桌面相框小组件</p>
  <p>
    <strong>简体中文</strong> · <a href="README.en.md">English</a> · <a href="FRIEND_PACKAGING_GUIDE.md">📦 Xcode 签名与 TestFlight 上架指南</a> · <a href="PRIVACY.md">🔒 隐私政策</a>
  </p>
</div>

> 本软件使用 **Google Antigravity** 辅助开发。

---

## 核心特性

### 1. 四种硬件级专属画幅（原生适配折叠屏 `iPhone Duo` 与 `iPad`）
应用启动时自动识别设备屏幕形态，并支持在工坊与设置中自由切换点对点超清导出分辨率：
- **直板 iPhone 竖屏 (`1290 × 2796`)**：`19.5:9` Super Retina XDR 全屏竖版构图
- **`iPhone Duo` 折叠态外屏 (`1398 × 2034`)**：专为 `5.4"` 外屏 `~10:14.5` 黄金比例定制裁切
- **`iPhone Duo` 展开态内屏 (`2670 × 1878`)**：调用 `4K UHD` 母片输出 `7.6"` 展开宽屏 `14.2:10` 点对点超清画质，界面在折叠/展开间无缝切换底部 `TabView` 与双栏 `NavigationSplitView`
- **`iPad` 4K 超清全画幅 (`3840 × 2160`)**：`4K UHD` 满血分辨率，横竖屏旋转、分屏（Split View）与台前调度（Stage Manager）均锐利清晰

### 2. 锁屏 / 主屏实景预览与 CoreImage 毛玻璃微调工坊
保存壁纸前即可实时预览最终上屏效果，告别盲存后文字看不清或主体被裁切：
- 一键切换 **「纯净原图 / 锁屏时钟预览 (`09:41`) / 主屏应用图标与毛玻璃 Dock 预览」**
- **左右取景焦点位移** (`-100% ... +100%`)：自由挑选 4K 风景中最惊艳的构图主体
- **毛玻璃高斯模糊** (`CoreImage` 边缘钳制无黑边模糊)：一键制作护眼不花眼的主屏背景
- **背景暗度微调**：增强白色锁屏时钟与桌面图标文字可读性

### 3. 原生 `App Intents` 快捷指令每日自动换壁纸
内置系统级 **`获取今日精选高清壁纸 (Get Today's Featured Wallpaper)`** 快捷指令动作：
- 支持在系统「快捷指令 → 自动化」中连接苹果官方「设定墙纸照片」动作，每天定时在后台无感自动更换锁屏或主屏壁纸
- 支持按设备画幅（含 `iPhone Duo` 内/外屏独立设定）及是否开启主屏毛玻璃模糊分别配置

### 4. `WidgetKit` 桌面每日风景相框小组件
包含独立 `DailyWallpaperWidgetExtension` 扩展，支持 **小号 (`Small`)、中号 (`Medium`)、大号 (`Large`)** 满铺高清风景画框与故事标题展示。

### 5. 多语言、多地区与纯净零追踪隐私保护
- **5 种界面语言 + 纯正图片故事匹配**：简体中文、繁體中文、English、日本語、한국어，内置跨区 `OHR.*` 图源故事匹配与 `ROW` 占位符清洗
- **16 个必应全球图源地区**、**白天 / 黑夜 / 跟随系统主题**、**一键拉取前 3 / 7 / 14 天精选壁纸**、**我的收藏夹（自动清理永久保护）**
- **零第三方 SDK、零广告、零数据收集**：仅使用无 Cookie `URLSession` 与只写相册权限（`NSPhotoLibraryAddUsageDescription`），内置 `ITSAppUsesNonExemptEncryption = false` 免出口合规弹窗

---

## 快速编译与打包（开箱即用 `.xcodeproj`）

本仓库根目录已直接提交生成好的原生 **`DailyWallpaperForBing.xcodeproj`**，**无需安装 CocoaPods、SPM 第三方依赖或任何命令行工具**：

1. 在 Mac 上使用 **Xcode 16+** 直接打开 `DailyWallpaperForBing.xcodeproj`
2. 在 **`Signing & Capabilities`** 中为 `DailyWallpaperForBing` 与 `DailyWallpaperWidgetExtension` 选择您的 Apple Developer **`Team`**（必要时修改 `Bundle Identifier` 前缀）
3. 选择 **`Any iOS Device (arm64)`** → 菜单栏 **`Product → Archive`** → **`Distribute App → TestFlight & App Store`**（或直接接入 **Xcode Cloud** 自动构建）

详细步骤与提审备注模板请参阅：**[FRIEND_PACKAGING_GUIDE.md](FRIEND_PACKAGING_GUIDE.md)**。

---

## 免责声明与开源协议

本应用为独立第三方工具，与 Microsoft Corporation 或 Apple Inc. 无隶属、赞助或官方背书关系。每日摄影图片版权归必应及各摄影师原作者所有，仅供个人壁纸欣赏使用。源代码基于 [MIT License](LICENSE) 开源。
