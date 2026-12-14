# 给朋友的 TestFlight / App Store 打包说明（2 分钟极速版）

你好！非常感谢帮忙打包上传这款免费工具应用 **Daily Wallpaper for Bing**。

本仓库已经是**零第三方依赖的纯原生 Swift + SwiftUI 工程**（不需要装 CocoaPods，也不需要装任何额外命令行工具），根目录自带现成且已通过云端 Xcode 编译验证的 **`DailyWallpaperForBing.xcodeproj`**！

你可以任选下面两种方式之一推送到 **TestFlight**：

---

## 方式 A：在本地 Mac 用 Xcode 手动打包上传（约 2 分钟）

1. 克隆本仓库并用 Xcode（Xcode 15.4 / Xcode 16+）双击打开根目录的 **`DailyWallpaperForBing.xcodeproj`**。
2. 在左侧项目导航栏点击顶部的 `DailyWallpaperForBing` 蓝图标，进入 **Signing & Capabilities**：
   - 选中 Target **`DailyWallpaperForBing`**（主程序）：勾选 `Automatically manage signing`，把 **Team** 下拉选为你自己的开发者账号；
   - 选中 Target **`DailyWallpaperWidgetExtension`**（桌面小组件）：同样把 **Team** 选为你自己的开发者账号。
   - *(注：如果提示默认包名 `com.biner6.dailywallpaperforbing` 已被占用，把主程序包名改成你名下的前缀如 `com.你的前缀.dailywallpaper`，小组件包名改成 `com.你的前缀.dailywallpaper.widget` 即可，工程没有绑定复杂的 App Group 证书，改包名零报错！)*
3. 顶部设备栏选择 **`Any iOS Device (arm64)`**，点击菜单栏 **`Product → Archive`**。
4. 归档完成后在弹出的 Organizer 窗口点击 **`Distribute App → TestFlight & App Store → Distribute`** 即可完成上传！

---

## 方式 B：开启苹果官方 Xcode Cloud 自动构建（一劳永逸，后续免手动打包）

1. 用 Xcode 打开工程并按上面第 2 步选好你的 **Team**（若改了 Bundle ID 可提交保存）。
2. 点击 Xcode 顶部菜单 **`Integrate → Create Workflow...`**（使用苹果开发者账号每月免费自带的 25 小时 Xcode Cloud 额度）。
3. 保持默认的 `Archive - iOS` 动作，Post-Actions 添加 **`TestFlight Internal Testing`**，关联本 GitHub 仓库分支即可。后续仓库 `main` 分支有更新时，苹果云端会自动编译并推上 TestFlight！

---

## App Store Connect 后台提审备注参考（防 4.2 说明）

将来从 TestFlight 转正式提审 App Store 时，可在后台填写：
- **隐私政策网址（Privacy Policy URL）**：  
  `https://github.com/biner6-coder/Daily-Wallpaper-for-Bing-iOS/blob/main/PRIVACY.md`
- **App 隐私问卷（App Privacy）**：选择 **“不，我们不从此 App 收集数据（Data Not Collected）”**。
- **审核备注（Notes for Review，帮助审核员一眼看到原生深度功能）**：
  > *Daily Wallpaper for Bing is a native SwiftUI wallpaper studio tailored for iPhone, iPhone Duo (foldable cover & inner 14.2:10 wide display), and iPad. Beyond browsing daily photography, it provides: (1) an interactive CoreImage Wallpaper Studio with live iOS Lock Screen clock & Home Screen icon overlays, Gaussian frosted-glass blur, contrast dimming, and multi-aspect focal framing; (2) native App Intents integration with Apple Shortcuts so users can automate daily wallpaper updates; and (3) interactive WidgetKit Home Screen widgets in Small, Medium, and Large sizes.*
