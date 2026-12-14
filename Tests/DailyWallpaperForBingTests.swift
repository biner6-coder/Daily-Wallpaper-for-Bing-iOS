import UIKit
import XCTest
@testable import DailyWallpaperForBing

final class DailyWallpaperForBingTests: XCTestCase {

    func testDeviceCanvasResolutionsAndDetection() {
        XCTAssertEqual(IosDeviceCanvasMode.iphoneStandard.targetPixelSize, CGSize(width: 1290, height: 2796))
        XCTAssertEqual(IosDeviceCanvasMode.iphoneDuoCover.targetPixelSize, CGSize(width: 1398, height: 2034))
        XCTAssertEqual(IosDeviceCanvasMode.iphoneDuoInner.targetPixelSize, CGSize(width: 2670, height: 1878))
        XCTAssertEqual(IosDeviceCanvasMode.ipadPro4K.targetPixelSize, CGSize(width: 3840, height: 2160))

        XCTAssertFalse(IosDeviceCanvasMode.iphoneStandard.prefers4KMaster)
        XCTAssertFalse(IosDeviceCanvasMode.iphoneDuoCover.prefers4KMaster)
        XCTAssertTrue(IosDeviceCanvasMode.iphoneDuoInner.prefers4KMaster)
        XCTAssertTrue(IosDeviceCanvasMode.ipadPro4K.prefers4KMaster)

        // Standard iPhone 16 Pro (393 x 852 pt)
        XCTAssertEqual(
            IosDeviceCanvasMode.detectDefault(isPadIdiom: false, widthPts: 393, heightPts: 852),
            .iphoneStandard
        )

        // Folded iPhone Duo cover display (~466 x 678 pt, ratio ~1.45)
        XCTAssertEqual(
            IosDeviceCanvasMode.detectDefault(isPadIdiom: false, widthPts: 466, heightPts: 678),
            .iphoneDuoCover
        )

        // Unfolded iPhone Duo 7.6" main display (~890 x 626 pt, ratio ~1.42, non-Pad idiom)
        XCTAssertEqual(
            IosDeviceCanvasMode.detectDefault(isPadIdiom: false, widthPts: 890, heightPts: 626),
            .iphoneDuoInner
        )

        // iPad Pro
        XCTAssertEqual(
            IosDeviceCanvasMode.detectDefault(isPadIdiom: true, widthPts: 1024, heightPts: 1366),
            .ipadPro4K
        )
    }

    func testBingArchiveParsingAndRowHeadlineExtraction() throws {
        let sampleJSON = """
        {
          "images": [
            {
              "enddate": "20261214",
              "url": "/th?id=OHR.DolomitesWinter_ROW1234567890_1920x1080.jpg&rf=LaDigue_1920x1080.jpg",
              "urlbase": "/th?id=OHR.DolomitesWinter_ROW1234567890",
              "copyright": "Tre Cime di Lavaredo in winter, Dolomites, Italy (© Author/Getty Images)",
              "copyrightlink": "/search?q=Dolomites",
              "title": "Info"
            }
          ]
        }
        """.data(using: .utf8)!

        let parsed = SharedBingService.parseArchiveJSON(
            data: sampleJSON,
            baseHost: "https://www.bing.com",
            region: "en-US"
        )
        XCTAssertEqual(parsed.count, 1)

        let item = parsed[0]
        XCTAssertEqual(item.date, "2026-12-14")
        XCTAssertEqual(item.title, "Tre Cime di Lavaredo in winter, Dolomites, Italy")
        XCTAssertEqual(item.urlPortrait, "https://www.bing.com/th?id=OHR.DolomitesWinter_ROW1234567890_1080x1920.jpg")
        XCTAssertEqual(item.url1080P, "https://www.bing.com/th?id=OHR.DolomitesWinter_ROW1234567890_1920x1080.jpg")
        XCTAssertEqual(item.url4K, "https://www.bing.com/th?id=OHR.DolomitesWinter_ROW1234567890_UHD.jpg")
        XCTAssertEqual(item.copyrightLink, "https://www.bing.com/search?q=Dolomites")
        XCTAssertEqual(item.extractAssetKey(), "OHR.DolomitesWinter")
    }

    func testFiveLanguagesAndTraditionalConversion() {
        let loc = LocalizationManager.shared
        for code in ["zh-CN", "zh-TW", "en-US", "ja-JP", "ko-KR"] {
            loc.apply(language: code)
            XCTAssertFalse(loc.t("NavToday").isEmpty)
            XCTAssertFalse(loc.t("CanvasDuoInnerTitle").isEmpty)
            XCTAssertFalse(loc.t("BtnSaveToPhotos").isEmpty)

            let keepStr = loc.f("LabelKeepDaysFmt", 30)
            XCTAssertTrue(keepStr.contains("30"))

            let cleanStr = loc.f("CleanDoneFmt", 12.34)
            XCTAssertTrue(cleanStr.contains("12.34"))
        }

        let traditional = ChineseConverter.toTraditional("高清风景壁纸与自动换壁纸")
        XCTAssertNotEqual(traditional, "高清风景壁纸与自动换壁纸")
    }

    func testImageStudioProcessorCropBlurAndDim() {
        // Create synthetic 1600x1000 landscape master image
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1.0
        fmt.opaque = true
        let master = UIGraphicsImageRenderer(size: CGSize(width: 1600, height: 1000), format: fmt).image { ctx in
            UIColor.systemTeal.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 800, height: 1000))
            UIColor.systemOrange.setFill()
            ctx.fill(CGRect(x: 800, y: 0, width: 800, height: 1000))
        }

        for mode in IosDeviceCanvasMode.allCases {
            let adj = StudioAdjustments(
                canvasMode: mode,
                horizontalPan: 0.35,
                blurRadius: 12.0,
                dimAmount: 0.20
            )
            let preview = ImageStudioProcessor.renderWallpaper(
                source: master,
                adjustments: adj,
                maxPreviewDimension: 600
            )
            let expectedRatio = mode.previewAspectRatio
            let actualRatio = preview.size.width / preview.size.height
            XCTAssertEqual(actualRatio, expectedRatio, accuracy: 0.02, "Aspect mismatch for \(mode.rawValue)")
        }
    }
}
