import Foundation

struct LanguageOption: Identifiable, Hashable {
    let code: String
    let nativeName: String
    var id: String { code }

    static let supported: [LanguageOption] = [
        LanguageOption(code: "zh-CN", nativeName: "简体中文"),
        LanguageOption(code: "zh-TW", nativeName: "繁體中文"),
        LanguageOption(code: "en-US", nativeName: "English"),
        LanguageOption(code: "ja-JP", nativeName: "日本語"),
        LanguageOption(code: "ko-KR", nativeName: "한국어")
    ]
}

final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    @Published private(set) var currentLanguage: String = AppSettings.detectSystemLanguage()
    private var table: [String: String]

    private init() {
        let initial = AppSettings.detectSystemLanguage()
        self.currentLanguage = initial
        self.table = Self.dictionary(for: initial)
    }

    func apply(language code: String) {
        let normalized = LanguageOption.supported.first(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame })?.code ?? "zh-CN"
        table = Self.dictionary(for: normalized)
        currentLanguage = normalized
    }

    func t(_ key: String) -> String {
        table[key] ?? Self.zhCN[key] ?? key
    }

    func f(_ key: String, _ args: CVarArg...) -> String {
        let pattern = t(key)
        let normalizedArgs: [CVarArg] = args.map { arg in
            if let i = arg as? Int { return Int32(clamping: i) }
            return arg
        }
        return String(format: pattern, arguments: normalizedArgs)
    }

    private static func dictionary(for code: String) -> [String: String] {
        switch code {
        case "zh-TW": return zhTW
        case "en-US": return enUS
        case "ja-JP": return jaJP
        case "ko-KR": return koKR
        default: return zhCN
        }
    }

    static let zhCN: [String: String] = [
        "NavToday": "今日精选",
        "NavGallery": "壁纸画廊",
        "NavAutomate": "自动换壁纸",
        "NavSettings": "设置",
        "DefaultTitle": "每日高清风景",

        "TodayHeader": "今日必应高清壁纸",
        "TodaySubtitle": "支持实景锁屏/主屏预览、毛玻璃微调与多画幅无损保存",
        "BtnOpenStudio": "预览微调并保存",
        "BtnQuickSave": "直接存原图",
        "BtnRefresh": "刷新",
        "BtnViewStory": "查看必应故事",
        "LoadingWallpaper": "正在获取高清壁纸...",

        "GalleryHeader": "历史与收藏画廊",
        "FilterAll": "全部已缓存",
        "FilterFavorites": "我的收藏",
        "BtnFetchPast3": "拉取前 3 天",
        "BtnFetchPast7": "拉取前 7 天",
        "BtnFetchPast14": "拉取前 14 天",
        "GalleryEmptyTitle": "暂无壁纸记录",
        "GalleryEmptyDesc": "点击上方按钮可一键拉取近期精选壁纸，或点亮爱心加入收藏夹。",

        "StudioTitle": "壁纸实景微调工坊",
        "OverlayClean": "纯净原图",
        "OverlayLock": "锁屏时钟预览",
        "OverlayHome": "主屏图标预览",
        "LabelCanvasPreset": "目标设备画幅裁切",
        "CanvasIphoneTitle": "直板 iPhone 竖屏",
        "CanvasIphoneDesc": "1290×2796 · 19.5:9 全屏竖版构图",
        "CanvasDuoCoverTitle": "iPhone Duo 外屏",
        "CanvasDuoCoverDesc": "1398×2034 · 5.4 英寸折叠态外屏专属比例",
        "CanvasDuoInnerTitle": "iPhone Duo 展开内屏",
        "CanvasDuoInnerDesc": "2670×1878 · 7.6 英寸 14.2:10 展开宽屏超清点对点",
        "CanvasIpadTitle": "iPad 4K 超清全画幅",
        "CanvasIpadDesc": "3840×2160 · 4K UHD 横竖旋转均清晰",
        "SliderPan": "左右取景焦点位移",
        "SliderBlur": "毛玻璃高斯模糊（主屏护眼防花）",
        "SliderDim": "背景暗度压暗（突出白色图标与时间）",
        "BtnResetStudio": "重置参数",
        "BtnSaveToPhotos": "导出并保存到系统相册",
        "BtnSaving": "正在渲染导出...",
        "SavedSuccessMsg": "已成功保存至系统“照片”相册！",
        "PhotoPermDeniedMsg": "请在系统设置中允许“仅添加照片”权限以保存壁纸。",

        "AutoHeader": "iOS 每日自动换壁纸向导",
        "AutoSubHeader": "通过本应用内置的原生 App Intents 快捷指令动作，无需后台常驻即可每天自动更换锁屏或主屏壁纸",
        "AutoStep1Title": "第 1 步：打开系统「快捷指令」→ 底部「自动化」",
        "AutoStep1Desc": "点击右上角“+”新建个人自动化，选择「特定时间」（例如每天上午 08:00），勾选“立即运行”。",
        "AutoStep2Title": "第 2 步：添加本应用的「获取今日精选高清壁纸」动作",
        "AutoStep2Desc": "在动作搜索框搜索“Daily Wallpaper”，选择「获取今日精选高清壁纸」，可按需选择直板 iPhone、iPhone Duo 内/外屏或 iPad 4K 画幅，还可开启主屏毛玻璃效果。",
        "AutoStep3Title": "第 3 步：连接系统「设定墙纸照片」动作",
        "AutoStep3Desc": "继续添加系统自带的「设定墙纸照片」动作（展开箭头关闭“显示预览”与“裁剪至主体”），即可每天全自动无感换好新壁纸！",
        "BtnOpenShortcuts": "打开系统「快捷指令」App",
        "WidgetTipTitle": "桌面每日风景相框小组件（WidgetKit）",
        "WidgetTipDesc": "长按 iPhone / iPhone Duo / iPad 桌面空白处 → 点击左上角“编辑 → 添加小组件”，搜索 Daily Wallpaper 即可添加小、中、大号每日风景画框。",

        "SettingsHeader": "应用设置",
        "SecDeviceTitle": "默认导出画幅模式",
        "SecAppearanceTitle": "语言与外观主题",
        "LabelLanguage": "界面语言",
        "LabelTheme": "外观模式",
        "ThemeSystem": "跟随系统",
        "ThemeLight": "☀️ 白天",
        "ThemeDark": "🌙 黑夜",
        "SecRegionTitle": "必应图源地区",
        "LabelRegion": "图源地区",
        "SecStorageTitle": "缓存管理与自动清理",
        "ChkAutoCleanup": "自动清理过期缓存（收藏夹壁纸永久保护）",
        "LabelKeepDaysFmt": "保留最近 %d 天缓存",
        "BtnCleanCacheNow": "立即清理过期缓存",
        "CleanDoneFmt": "清理完成，已释放 %.2f MB 缓存空间。",
        "SecAboutTitle": "关于应用与隐私政策",
        "LabelVersion": "当前版本",
        "BtnPrivacyPolicy": "隐私政策 (Privacy Policy)",
        "BtnSupportPage": "开源主页与支持反馈",
        "AboutDisclaimer": "独立第三方应用，与 Microsoft Corporation 或 Apple Inc. 无隶属或官方背书关系。每日图片版权归必应及各摄影师原作者所有，仅供个人壁纸使用。",

        "WidgetDisplayName": "每日精选风景画框",
        "WidgetDescription": "在桌面上每天自动展示高清风景摄影与故事标题。"
    ]

    static let zhTW: [String: String] = [
        "NavToday": "今日精選",
        "NavGallery": "桌布畫廊",
        "NavAutomate": "自動換桌布",
        "NavSettings": "設定",
        "DefaultTitle": "每日高畫質風景",

        "TodayHeader": "今日必應高畫質桌布",
        "TodaySubtitle": "支援實景鎖定畫面/主畫面預覽、毛玻璃微調與多畫幅無損儲存",
        "BtnOpenStudio": "預覽微調並儲存",
        "BtnQuickSave": "直接存原圖",
        "BtnRefresh": "重新整理",
        "BtnViewStory": "查看必應故事",
        "LoadingWallpaper": "正在取得高畫質桌布...",

        "GalleryHeader": "歷史與收藏畫廊",
        "FilterAll": "全部已快取",
        "FilterFavorites": "我的收藏",
        "BtnFetchPast3": "拉取前 3 天",
        "BtnFetchPast7": "拉取前 7 天",
        "BtnFetchPast14": "拉取前 14 天",
        "GalleryEmptyTitle": "尚無桌布紀錄",
        "GalleryEmptyDesc": "點擊上方按鈕可一鍵拉取近期精選桌布，或點亮愛心加入收藏夾。",

        "StudioTitle": "桌布實景微調工坊",
        "OverlayClean": "純淨原圖",
        "OverlayLock": "鎖定畫面預覽",
        "OverlayHome": "主畫面圖示預覽",
        "LabelCanvasPreset": "目標裝置畫幅裁切",
        "CanvasIphoneTitle": "直板 iPhone 直向",
        "CanvasIphoneDesc": "1290×2796 · 19.5:9 全螢幕直版構圖",
        "CanvasDuoCoverTitle": "iPhone Duo 外螢幕",
        "CanvasDuoCoverDesc": "1398×2034 · 5.4 吋摺疊態外螢幕專屬比例",
        "CanvasDuoInnerTitle": "iPhone Duo 展開內螢幕",
        "CanvasDuoInnerDesc": "2670×1878 · 7.6 吋 14.2:10 展開寬螢幕點對點高畫質",
        "CanvasIpadTitle": "iPad 4K 超高畫質全畫幅",
        "CanvasIpadDesc": "3840×2160 · 4K UHD 橫直旋轉皆清晰",
        "SliderPan": "左右取景焦點位移",
        "SliderBlur": "毛玻璃高斯模糊（主畫面防眼花）",
        "SliderDim": "背景暗度壓暗（凸顯白色圖示與時間）",
        "BtnResetStudio": "重設參數",
        "BtnSaveToPhotos": "匯出並儲存至系統相簿",
        "BtnSaving": "正在算圖匯出...",
        "SavedSuccessMsg": "已成功儲存至系統「照片」相簿！",
        "PhotoPermDeniedMsg": "請於系統設定允許「僅加入照片」權限以儲存桌布。",

        "AutoHeader": "iOS 每日自動換桌布精靈",
        "AutoSubHeader": "透過內建原生 App Intents 捷徑動作，無需背景常駐即可每天自動更換鎖定畫面或主畫面桌布",
        "AutoStep1Title": "第 1 步：開啟系統「捷徑」→ 底部「自動化」",
        "AutoStep1Desc": "點擊右上角「+」新增個人自動化，選擇「特定時間」（例如每天上午 08:00），勾選「立即執行」。",
        "AutoStep2Title": "第 2 步：加入本程式的「取得今日精選高畫質桌布」動作",
        "AutoStep2Desc": "搜尋「Daily Wallpaper」，選擇「取得今日精選高畫質桌布」，可選 iPhone、iPhone Duo 內/外螢幕或 iPad 4K 畫幅與毛玻璃效果。",
        "AutoStep3Title": "第 3 步：連接系統「設定背景圖片照片」動作",
        "AutoStep3Desc": "繼續加入系統內建的「設定背景圖片照片」動作（關閉「顯示預覽」），即可每天全自動更換新桌布！",
        "BtnOpenShortcuts": "開啟系統「捷徑」App",
        "WidgetTipTitle": "桌面每日風景相框小工具（WidgetKit）",
        "WidgetTipDesc": "長按桌面空白處 → 點擊左上角新增小工具，搜尋 Daily Wallpaper 即可加入小、中、大號每日風景相框。",

        "SettingsHeader": "應用程式設定",
        "SecDeviceTitle": "預設匯出畫幅模式",
        "SecAppearanceTitle": "語言與外觀主題",
        "LabelLanguage": "介面語言",
        "LabelTheme": "外觀模式",
        "ThemeSystem": "跟隨系統",
        "ThemeLight": "☀️ 白天",
        "ThemeDark": "🌙 黑夜",
        "SecRegionTitle": "必應圖源地區",
        "LabelRegion": "圖源地區",
        "SecStorageTitle": "快取管理與自動清理",
        "ChkAutoCleanup": "自動清理過期快取（收藏夾桌布永久保護）",
        "LabelKeepDaysFmt": "保留最近 %d 天快取",
        "BtnCleanCacheNow": "立即清理過期快取",
        "CleanDoneFmt": "清理完成，已釋放 %.2f MB 快取空間。",
        "SecAboutTitle": "關於應用與隱私權政策",
        "LabelVersion": "目前版本",
        "BtnPrivacyPolicy": "隱私權政策 (Privacy Policy)",
        "BtnSupportPage": "開源主頁與支援回報",
        "AboutDisclaimer": "獨立第三方應用程式，與 Microsoft Corporation 或 Apple Inc. 無隸屬或官方背書關係。每日圖片版權歸必應及各攝影師原作者所有，僅供個人桌布使用。",

        "WidgetDisplayName": "每日精選風景相框",
        "WidgetDescription": "在桌面上每天自動展示高畫質風景攝影與故事標題。"
    ]

    static let enUS: [String: String] = [
        "NavToday": "Today",
        "NavGallery": "Gallery",
        "NavAutomate": "Auto-Set",
        "NavSettings": "Settings",
        "DefaultTitle": "Daily UHD Landscape",

        "TodayHeader": "Today's Featured Wallpaper",
        "TodaySubtitle": "Live Lock/Home Screen preview, CoreImage frosted glass studio & multi-canvas export",
        "BtnOpenStudio": "Preview, Tune & Save",
        "BtnQuickSave": "Quick Save",
        "BtnRefresh": "Refresh",
        "BtnViewStory": "View Photo Story",
        "LoadingWallpaper": "Fetching UHD wallpaper...",

        "GalleryHeader": "History & Favorites",
        "FilterAll": "All Cached",
        "FilterFavorites": "Favorites",
        "BtnFetchPast3": "Past 3 Days",
        "BtnFetchPast7": "Past 7 Days",
        "BtnFetchPast14": "Past 14 Days",
        "GalleryEmptyTitle": "No Wallpapers Yet",
        "GalleryEmptyDesc": "Tap one of the buttons above to fetch recent daily landscapes or heart your favorites.",

        "StudioTitle": "Wallpaper Preview & Studio",
        "OverlayClean": "Clean Photo",
        "OverlayLock": "Lock Screen",
        "OverlayHome": "Home Screen",
        "LabelCanvasPreset": "Target Device Aspect & Resolution",
        "CanvasIphoneTitle": "iPhone Portrait",
        "CanvasIphoneDesc": "1290×2796 · 19.5:9 Super Retina full-bleed portrait",
        "CanvasDuoCoverTitle": "iPhone Duo Cover",
        "CanvasDuoCoverDesc": "1398×2034 · Tailored for 5.4\" folded cover screen",
        "CanvasDuoInnerTitle": "iPhone Duo Unfolded",
        "CanvasDuoInnerDesc": "2670×1878 · Crisp 14.2:10 canvas for 7.6\" unfolded display",
        "CanvasIpadTitle": "iPad Full 4K UHD",
        "CanvasIpadDesc": "3840×2160 · Razor-sharp across portrait & landscape rotation",
        "SliderPan": "Horizontal Subject Framing",
        "SliderBlur": "Frosted Glass Gaussian Blur",
        "SliderDim": "Contrast Dimming (for white icons & clock)",
        "BtnResetStudio": "Reset",
        "BtnSaveToPhotos": "Render & Save to Photos",
        "BtnSaving": "Rendering...",
        "SavedSuccessMsg": "Saved to your Photos library!",
        "PhotoPermDeniedMsg": "Please allow 'Add Photos Only' permission in iOS Settings.",

        "AutoHeader": "Daily Auto-Wallpaper via Shortcuts",
        "AutoSubHeader": "Use our built-in native App Intents action with Apple Shortcuts to update your Lock or Home Screen automatically every morning",
        "AutoStep1Title": "Step 1: Open Apple Shortcuts → Automation",
        "AutoStep1Desc": "Tap '+' to create a Personal Automation, choose 'Time of Day' (e.g. 08:00 AM Daily), and select 'Run Immediately'.",
        "AutoStep2Title": "Step 2: Add 'Get Today's Featured Wallpaper'",
        "AutoStep2Desc": "Search for 'Daily Wallpaper' and add 'Get Today's Featured Wallpaper'. Pick iPhone, iPhone Duo Cover/Unfolded, or iPad 4K, plus optional frosted blur.",
        "AutoStep3Title": "Step 3: Connect to iOS 'Set Wallpaper Photo'",
        "AutoStep3Desc": "Add Apple's built-in 'Set Wallpaper Photo' action (turn off 'Show Preview'), and your device will refresh its wallpaper automatically every day!",
        "BtnOpenShortcuts": "Open Apple Shortcuts App",
        "WidgetTipTitle": "Home Screen Photo Frame Widgets (WidgetKit)",
        "WidgetTipDesc": "Long-press your iPhone, iPhone Duo, or iPad Home Screen → tap Edit → Add Widget → search 'Daily Wallpaper' for Small, Medium & Large photo frames.",

        "SettingsHeader": "Settings",
        "SecDeviceTitle": "Default Export Canvas",
        "SecAppearanceTitle": "Language & Appearance",
        "LabelLanguage": "Display Language",
        "LabelTheme": "Appearance",
        "ThemeSystem": "System",
        "ThemeLight": "☀️ Light",
        "ThemeDark": "🌙 Dark",
        "SecRegionTitle": "Wallpaper Region",
        "LabelRegion": "Bing Market",
        "SecStorageTitle": "Cache & Automatic Cleanup",
        "ChkAutoCleanup": "Auto-clean expired cache (Favorites are always kept)",
        "LabelKeepDaysFmt": "Keep recent %d days",
        "BtnCleanCacheNow": "Clean Expired Cache Now",
        "CleanDoneFmt": "Cleanup complete — %.2f MB freed.",
        "SecAboutTitle": "About & Privacy Policy",
        "LabelVersion": "Version",
        "BtnPrivacyPolicy": "Privacy Policy",
        "BtnSupportPage": "Support & GitHub Page",
        "AboutDisclaimer": "Independent third-party application, not affiliated with, sponsored by, or endorsed by Microsoft Corporation or Apple Inc. Photographs remain copyright of Bing and respective photographers.",

        "WidgetDisplayName": "Daily Landscape Frame",
        "WidgetDescription": "Showcases today's featured landscape photography right on your Home Screen."
    ]

    static let jaJP: [String: String] = [
        "NavToday": "今日の壁紙",
        "NavGallery": "ギャラリー",
        "NavAutomate": "自動変更",
        "NavSettings": "設定",
        "DefaultTitle": "毎日の高画質風景",

        "TodayHeader": "今日のおすすめ高画質壁紙",
        "TodaySubtitle": "ロック/ホーム実画面プレビュー、すりガラス調整、最適アスペクト比で保存",
        "BtnOpenStudio": "プレビュー＆微調整して保存",
        "BtnQuickSave": "そのまま保存",
        "BtnRefresh": "更新",
        "BtnViewStory": "ストーリー詳細",
        "LoadingWallpaper": "高画質壁紙を取得中...",

        "GalleryHeader": "履歴＆お気に入り",
        "FilterAll": "すべて",
        "FilterFavorites": "お気に入り",
        "BtnFetchPast3": "過去 3 日分",
        "BtnFetchPast7": "過去 7 日分",
        "BtnFetchPast14": "過去 14 日分",
        "GalleryEmptyTitle": "壁紙がまだありません",
        "GalleryEmptyDesc": "上のボタンから過去の壁紙を一括取得するか、ハートでお気に入り登録できます。",

        "StudioTitle": "壁紙プレビュー＆スタジオ",
        "OverlayClean": "写真のみ",
        "OverlayLock": "ロック画面",
        "OverlayHome": "ホーム画面",
        "LabelCanvasPreset": "デバイス画面サイズ・比率",
        "CanvasIphoneTitle": "iPhone 縦向き",
        "CanvasIphoneDesc": "1290×2796 · 19.5:9 フルスクリーン縦構図",
        "CanvasDuoCoverTitle": "iPhone Duo カバー画面",
        "CanvasDuoCoverDesc": "1398×2034 · 5.4インチ折りたたみ外画面比率",
        "CanvasDuoInnerTitle": "iPhone Duo メイン展開画面",
        "CanvasDuoInnerDesc": "2670×1878 · 7.6インチ 14.2:10 展開ディスプレイ専用高精細",
        "CanvasIpadTitle": "iPad 4K UHD フルサイズ",
        "CanvasIpadDesc": "3840×2160 · 縦横回転しても美しい4K解像度",
        "SliderPan": "左右フレーミング位置調整",
        "SliderBlur": "すりガラスぼかし（アイコンを見やすく）",
        "SliderDim": "背景の暗さ調整（白い文字をくっきり）",
        "BtnResetStudio": "リセット",
        "BtnSaveToPhotos": "書き出して「写真」に保存",
        "BtnSaving": "書き出し中...",
        "SavedSuccessMsg": "「写真」アプリに保存しました！",
        "PhotoPermDeniedMsg": "設定アプリで「写真のみ追加」権限を許可してください。",

        "AutoHeader": "ショートカットで毎日自動壁紙変更",
        "AutoSubHeader": "内蔵のネイティブ App Intents アクションと「ショートカット」を連携し、毎朝自動で壁紙を更新できます",
        "AutoStep1Title": "ステップ 1：「ショートカット」→「オートメーション」",
        "AutoStep1Desc": "右上の「＋」から「時刻」（例：毎日 08:00）を選び、「すぐに実行」を選択します。",
        "AutoStep2Title": "ステップ 2：「今日のおすすめ壁紙を取得」を追加",
        "AutoStep2Desc": "「Daily Wallpaper」を検索して追加し、iPhone / iPhone Duo / iPad 4K 比率やぼかし効果を選びます。",
        "AutoStep3Title": "ステップ 3：標準の「壁紙の写真を設定」に接続",
        "AutoStep3Desc": "iOS 標準の「壁紙の写真を設定」アクション（プレビュー表示オフ）を繋げば毎日自動で更新されます！",
        "BtnOpenShortcuts": "「ショートカット」アプリを開く",
        "WidgetTipTitle": "ホーム画面フォトフレーム（WidgetKit）",
        "WidgetTipDesc": "ホーム画面を長押し → 左上の編集 → ウィジェットを追加から小・中・大サイズの風景ウィジェットを配置できます。",

        "SettingsHeader": "設定",
        "SecDeviceTitle": "既定の書き出し画面比率",
        "SecAppearanceTitle": "言語とテーマ",
        "LabelLanguage": "表示言語",
        "LabelTheme": "外観モード",
        "ThemeSystem": "システム連動",
        "ThemeLight": "☀️ ライト",
        "ThemeDark": "🌙 ダーク",
        "SecRegionTitle": "画像ソース地域",
        "LabelRegion": "Bing 地域",
        "SecStorageTitle": "キャッシュ管理と自動整理",
        "ChkAutoCleanup": "古いキャッシュを自動削除（お気に入りは保護）",
        "LabelKeepDaysFmt": "直近 %d 日分を保持",
        "BtnCleanCacheNow": "今すぐキャッシュ整理",
        "CleanDoneFmt": "整理完了：%.2f MB を解放しました。",
        "SecAboutTitle": "アプリ情報とプライバシーポリシー",
        "LabelVersion": "バージョン",
        "BtnPrivacyPolicy": "プライバシーポリシー",
        "BtnSupportPage": "サポート・GitHub を開く",
        "AboutDisclaimer": "独立したサードパーティ製アプリであり、Microsoft Corporation または Apple Inc. とは提携していません。写真の著作権は Bing および各撮影者に帰属します。",

        "WidgetDisplayName": "毎日の風景フォトフレーム",
        "WidgetDescription": "ホーム画面に毎日の高画質風景写真とタイトルを表示します。"
    ]

    static let koKR: [String: String] = [
        "NavToday": "오늘의 배경",
        "NavGallery": "갤러리",
        "NavAutomate": "자동 변경",
        "NavSettings": "설정",
        "DefaultTitle": "매일 고화질 풍경",

        "TodayHeader": "오늘의 추천 고화질 배경화면",
        "TodaySubtitle": "잠금/홈 화면 미리보기, 블러 스튜디오 및 기기별 맞춤 비율 저장",
        "BtnOpenStudio": "미리보기·보정 후 저장",
        "BtnQuickSave": "원본 바로 저장",
        "BtnRefresh": "새로 고침",
        "BtnViewStory": "스토리 보기",
        "LoadingWallpaper": "고화질 배경화면 불러오는 중...",

        "GalleryHeader": "히스토리 및 즐겨찾기",
        "FilterAll": "전체 캐시",
        "FilterFavorites": "즐겨찾기",
        "BtnFetchPast3": "최근 3일",
        "BtnFetchPast7": "최근 7일",
        "BtnFetchPast14": "최근 14일",
        "GalleryEmptyTitle": "저장된 배경화면 없음",
        "GalleryEmptyDesc": "위 버튼으로 최근 배경화면을 가져오거나 하트를 눌러 즐겨찾기에 추가하세요.",

        "StudioTitle": "배경화면 미리보기 & 스튜디오",
        "OverlayClean": "원본 사진",
        "OverlayLock": "잠금 화면",
        "OverlayHome": "홈 화면",
        "LabelCanvasPreset": "기기 맞춤 화면 비율",
        "CanvasIphoneTitle": "일반 iPhone 세로형",
        "CanvasIphoneDesc": "1290×2796 · 19.5:9 풀스크린 세로 비율",
        "CanvasDuoCoverTitle": "iPhone Duo 커버 화면",
        "CanvasDuoCoverDesc": "1398×2034 · 5.4인치 접힌 외부 화면 맞춤 비율",
        "CanvasDuoInnerTitle": "iPhone Duo 펼친 메인 화면",
        "CanvasDuoInnerDesc": "2670×1878 · 7.6인치 14.2:10 대화면 초고화질 비율",
        "CanvasIpadTitle": "iPad 4K UHD 전체 화면",
        "CanvasIpadDesc": "3840×2160 · 가로/세로 회전에도 선명한 4K 해상도",
        "SliderPan": "좌우 구도 위치 조절",
        "SliderBlur": "가우시안 블러 (홈 화면 아이콘 가독성 향상)",
        "SliderDim": "배경 어둡기 조절 (흰색 시계·글자 강조)",
        "BtnResetStudio": "초기화",
        "BtnSaveToPhotos": "렌더링 및 사진 앱에 저장",
        "BtnSaving": "저장 중...",
        "SavedSuccessMsg": "시스템 '사진' 앱에 저장되었습니다!",
        "PhotoPermDeniedMsg": "설정에서 '사진 추가 전용' 권한을 허용해 주세요.",

        "AutoHeader": "단축어로 매일 자동 배경화면 변경",
        "AutoSubHeader": "내장된 네이티브 App Intents 동작과 iOS '단축어' 자동화를 연결해 매일 아침 배경화면을 자동 변경하세요",
        "AutoStep1Title": "1단계: '단축어' 앱 → 하단 '자동화'",
        "AutoStep1Desc": "오른쪽 상단 '+'를 눌러 '특정 시간'(예: 매일 오전 08:00)을 선택하고 '즉시 실행'을 켭니다.",
        "AutoStep2Title": "2단계: '오늘의 추천 배경화면 가져오기' 추가",
        "AutoStep2Desc": "'Daily Wallpaper'를 검색해 동작을 추가하고 iPhone, iPhone Duo 내/외부 화면 또는 iPad 4K 비율을 선택합니다.",
        "AutoStep3Title": "3단계: iOS 기본 '배경화면 사진 설정' 연결",
        "AutoStep3Desc": "기본 '배경화면 사진 설정' 동작('미리보기 보기' 끔)을 연결하면 매일 자동으로 새 배경화면이 적용됩니다!",
        "BtnOpenShortcuts": "'단축어' 앱 열기",
        "WidgetTipTitle": "홈 화면 풍경 액자 위젯 (WidgetKit)",
        "WidgetTipDesc": "홈 화면 길게 누르기 → 편집 → 위젯 추가에서 소·중·대형 풍경 액자 위젯을 추가해 보세요.",

        "SettingsHeader": "설정",
        "SecDeviceTitle": "기본 저장 화면 비율",
        "SecAppearanceTitle": "언어 및 테마",
        "LabelLanguage": "표시 언어",
        "LabelTheme": "테마 모드",
        "ThemeSystem": "시스템 설정",
        "ThemeLight": "☀️ 라이트",
        "ThemeDark": "🌙 다크",
        "SecRegionTitle": "이미지 지역",
        "LabelRegion": "Bing 지역",
        "SecStorageTitle": "캐시 관리 및 자동 정리",
        "ChkAutoCleanup": "오래된 캐시 자동 삭제 (즐겨찾기 영구 보호)",
        "LabelKeepDaysFmt": "최근 %d일 보관",
        "BtnCleanCacheNow": "지금 캐시 정리",
        "CleanDoneFmt": "정리 완료 — %.2f MB 확보됨.",
        "SecAboutTitle": "앱 정보 및 개인정보 처리방침",
        "LabelVersion": "현재 버전",
        "BtnPrivacyPolicy": "개인정보 처리방침",
        "BtnSupportPage": "지원 및 GitHub 페이지",
        "AboutDisclaimer": "독립 서드파티 앱으로 Microsoft Corporation 또는 Apple Inc.와 제휴하거나 보증받지 않습니다. 사진 저작권은 Bing 및 각 사진작가에게 있습니다.",

        "WidgetDisplayName": "매일 풍경 액자",
        "WidgetDescription": "홈 화면에서 매일 새로운 고화질 풍경 사진과 스토리를 감상하세요."
    ]
}
