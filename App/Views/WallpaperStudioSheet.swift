import SwiftUI
import UIKit

struct WallpaperStudioSheet: View {
    let item: WallpaperItem
    let initialCanvas: IosDeviceCanvasMode
    let onSaved: () -> Void

    @ObservedObject private var loc = LocalizationManager.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var adjustments: StudioAdjustments
    @State private var overlayMode: PreviewOverlayMode = .lockScreen
    @State private var masterImage: UIImage?
    @State private var previewImage: UIImage?
    @State private var isLoadingMaster = false
    @State private var isExporting = false
    @State private var errorMessage: String?

    init(item: WallpaperItem, initialCanvas: IosDeviceCanvasMode, onSaved: @escaping () -> Void) {
        self.item = item
        self.initialCanvas = initialCanvas
        self.onSaved = onSaved
        _adjustments = State(initialValue: StudioAdjustments(canvasMode: initialCanvas))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    overlayModePicker
                    liveDeviceMockupCard
                    canvasPresetSelector
                    adjustmentSlidersCard
                    exportActionButtons
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 28 : 16)
                .padding(.vertical, 14)
                .frame(maxWidth: 860)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(loc.t("StudioTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(loc.t("BtnResetStudio")) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            adjustments.horizontalPan = 0.0
                            adjustments.blurRadius = 0.0
                            adjustments.dimAmount = 0.0
                        }
                    }
                }
            }
            .alert("Photos", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .task(id: adjustments.canvasMode.prefers4KMaster) {
                await loadMasterForCurrentCanvas()
            }
            .onChange(of: adjustments) { _, newAdj in
                regeneratePreview(using: newAdj)
            }
        }
    }

    private var overlayModePicker: some View {
        Picker("", selection: $overlayMode) {
            Text(loc.t("OverlayClean")).tag(PreviewOverlayMode.clean)
            Text(loc.t("OverlayLock")).tag(PreviewOverlayMode.lockScreen)
            Text(loc.t("OverlayHome")).tag(PreviewOverlayMode.homeScreen)
        }
        .pickerStyle(.segmented)
    }

    private var liveDeviceMockupCard: some View {
        let ratio = adjustments.canvasMode.previewAspectRatio
        let maxPreviewHeight: CGFloat = ratio > 1.1 ? 300 : 410
        let targetPixels = adjustments.canvasMode.targetPixelSize

        return ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.black)

            if let preview = previewImage {
                Image(uiImage: preview)
                    .resizable()
                    .scaledToFill()
                    .overlay {
                        mockupOverlay(isLandscapeCanvas: ratio > 1.1)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(5)
            } else {
                ProgressView()
                    .tint(.white)
            }

            if isLoadingMaster {
                ProgressView()
                    .padding(12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .aspectRatio(ratio, contentMode: .fit)
        .frame(maxHeight: maxPreviewHeight)
        .shadow(color: .black.opacity(0.22), radius: 16, y: 8)
        .overlay(alignment: .topTrailing) {
            Text("\(Int(targetPixels.width))×\(Int(targetPixels.height))")
                .font(.caption2.monospacedDigit().weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(14)
        }
    }

    @ViewBuilder
    private func mockupOverlay(isLandscapeCanvas: Bool) -> some View {
        switch overlayMode {
        case .clean:
            EmptyView()

        case .lockScreen:
            VStack(spacing: 4) {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.top, isLandscapeCanvas ? 14 : 22)

                Text(Self.lockScreenDateString())
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.92))

                Text("09:41")
                    .font(.system(size: isLandscapeCanvas ? 52 : 64, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.28), radius: 6, y: 2)

                Spacer()

                HStack {
                    Image(systemName: "flashlight.off.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                    Spacer()
                    Image(systemName: "camera.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .padding(.horizontal, 24)

                Capsule()
                    .fill(.white.opacity(0.85))
                    .frame(width: 96, height: 4)
                    .padding(.top, 6)
                    .padding(.bottom, 10)
            }

        case .homeScreen:
            let cols = isLandscapeCanvas ? 6 : 4
            let rows = isLandscapeCanvas ? 2 : 4
            let palette: [Color] = [.blue, .green, .orange, .pink, .purple, .teal, .indigo, .mint]

            VStack {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: cols),
                    spacing: isLandscapeCanvas ? 12 : 16
                ) {
                    ForEach(0..<(cols * rows), id: \.self) { idx in
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(palette[idx % palette.count].opacity(0.88).gradient)
                                .frame(width: 36, height: 36)
                                .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
                            Capsule()
                                .fill(.white.opacity(0.88))
                                .frame(width: 26, height: 4)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, isLandscapeCanvas ? 22 : 34)

                Spacer()

                HStack(spacing: 16) {
                    ForEach(0..<4, id: \.self) { idx in
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette[(idx + 2) % palette.count].gradient)
                            .frame(width: 36, height: 36)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.bottom, 12)
            }
        }
    }

    private var canvasPresetSelector: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(loc.t("LabelCanvasPreset"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                spacing: 10
            ) {
                ForEach(IosDeviceCanvasMode.allCases) { mode in
                    let isSelected = adjustments.canvasMode == mode
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            adjustments.canvasMode = mode
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: Self.iconName(for: mode))
                                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                                Text(loc.t(mode.titleKey()))
                                    .font(.footnote.weight(.bold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            Text(loc.t(mode.descKey()))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var adjustmentSlidersCard: some View {
        VStack(spacing: 16) {
            sliderRow(
                icon: "arrow.left.and.right.square",
                title: loc.t("SliderPan"),
                valueText: String(format: "%+.0f%%", adjustments.horizontalPan * 100),
                value: $adjustments.horizontalPan,
                range: -1.0...1.0
            )
            Divider()
            sliderRow(
                icon: "aqi.medium",
                title: loc.t("SliderBlur"),
                valueText: String(format: "%.0f px", adjustments.blurRadius),
                value: $adjustments.blurRadius,
                range: 0.0...28.0
            )
            Divider()
            sliderRow(
                icon: "sun.min.fill",
                title: loc.t("SliderDim"),
                valueText: String(format: "%.0f%%", adjustments.dimAmount * 100),
                value: $adjustments.dimAmount,
                range: 0.0...0.55
            )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private func sliderRow(
        icon: String,
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.footnote.weight(.semibold))
                Spacer()
                Text(valueText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
        }
    }

    private var exportActionButtons: some View {
        HStack(spacing: 12) {
            Button {
                Task { await exportAndSaveToPhotos() }
            } label: {
                HStack(spacing: 8) {
                    if isExporting {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "square.and.arrow.down.fill")
                    }
                    Text(isExporting ? loc.t("BtnSaving") : loc.t("BtnSaveToPhotos"))
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 16))
            .disabled(masterImage == nil || isExporting)

            if let preview = previewImage {
                ShareLink(
                    item: Image(uiImage: preview),
                    preview: SharePreview(item.title, image: Image(uiImage: preview))
                ) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.headline)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 16)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.roundedRectangle(radius: 16))
            }
        }
    }

    private func loadMasterForCurrentCanvas() async {
        isLoadingMaster = true
        defer { isLoadingMaster = false }
        do {
            let loaded = try await SharedBingService.shared.loadOrDownloadImage(
                for: item,
                prefer4K: adjustments.canvasMode.prefers4KMaster
            )
            self.masterImage = loaded
            regeneratePreview(using: adjustments)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func regeneratePreview(using currentAdjustments: StudioAdjustments) {
        guard let source = masterImage else { return }
        let rendered = ImageStudioProcessor.renderWallpaper(
            source: source,
            adjustments: currentAdjustments,
            maxPreviewDimension: 960
        )
        self.previewImage = rendered
    }

    private func exportAndSaveToPhotos() async {
        guard let source = masterImage, !isExporting else { return }
        isExporting = true
        defer { isExporting = false }

        let currentAdj = adjustments
        let fullRes = await Task.detached(priority: .userInitiated) {
            ImageStudioProcessor.renderWallpaper(
                source: source,
                adjustments: currentAdj,
                maxPreviewDimension: nil
            )
        }.value

        do {
            try await PhotoLibrarySaver.saveImageToPhotos(fullRes)
            onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func iconName(for mode: IosDeviceCanvasMode) -> String {
        switch mode {
        case .iphoneStandard: return "iphone"
        case .iphoneDuoCover: return "rectangle.portrait.split.2x1"
        case .iphoneDuoInner: return "rectangle.split.2x1"
        case .ipadPro4K: return "ipad.landscape"
        }
    }

    private static func lockScreenDateString() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEEE, MMM d"
        return fmt.string(from: Date())
    }
}
