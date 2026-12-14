import SwiftUI

struct ShortcutsGuideView: View {
    @ObservedObject private var loc = LocalizationManager.shared
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroBanner

                stepCard(
                    number: "1",
                    icon: "alarm.fill",
                    tint: .orange,
                    title: loc.t("AutoStep1Title"),
                    desc: loc.t("AutoStep1Desc")
                )

                stepCard(
                    number: "2",
                    icon: "sparkles.rectangle.stack.fill",
                    tint: .accentColor,
                    title: loc.t("AutoStep2Title"),
                    desc: loc.t("AutoStep2Desc")
                )

                stepCard(
                    number: "3",
                    icon: "iphone.and.arrow.forward",
                    tint: .green,
                    title: loc.t("AutoStep3Title"),
                    desc: loc.t("AutoStep3Desc")
                )

                Button {
                    if let url = URL(string: "shortcuts://") {
                        openURL(url)
                    }
                } label: {
                    Label(loc.t("BtnOpenShortcuts"), systemImage: "arrow.up.forward.app.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 16))

                widgetTipCard
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 28 : 16)
            .padding(.vertical, 16)
            .frame(maxWidth: 860)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(loc.t("NavAutomate"))
    }

    private var heroBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "wand.and.stars.inverse")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(loc.t("AutoHeader"))
                    .font(.title3.weight(.bold))
            }
            Text(loc.t("AutoSubHeader"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private func stepCard(number: String, icon: String, tint: Color, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.16))
                    .frame(width: 42, height: 42)
                Image(systemName: icon)
                    .font(.headline)
                    .foregroundStyle(tint)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(desc)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }

    private var widgetTipCard: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "square.grid.2x2.fill")
                .font(.title2)
                .foregroundStyle(.purple)
                .frame(width: 42, height: 42)
                .background(Color.purple.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(loc.t("WidgetTipTitle"))
                    .font(.headline)
                Text(loc.t("WidgetTipDesc"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }
}

struct SettingsView: View {
    @EnvironmentObject private var vm: AppViewModel
    @ObservedObject private var loc = LocalizationManager.shared

    var body: some View {
        Form {
            Section(loc.t("SecDeviceTitle")) {
                ForEach(IosDeviceCanvasMode.allCases) { mode in
                    Button {
                        vm.updateDefaultCanvas(mode)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(loc.t(mode.titleKey()))
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text(loc.t(mode.descKey()))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if vm.settings.canvasMode == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.accentColor)
                                    .font(.title3)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            Section(loc.t("SecAppearanceTitle")) {
                Picker(loc.t("LabelLanguage"), selection: Binding(
                    get: { vm.settings.language },
                    set: { vm.updateLanguage($0) }
                )) {
                    ForEach(LanguageOption.supported) { opt in
                        Text(opt.nativeName).tag(opt.code)
                    }
                }

                Picker(loc.t("LabelTheme"), selection: Binding(
                    get: { vm.settings.theme },
                    set: { vm.updateTheme($0) }
                )) {
                    Text(loc.t("ThemeSystem")).tag(AppThemeMode.system)
                    Text(loc.t("ThemeLight")).tag(AppThemeMode.light)
                    Text(loc.t("ThemeDark")).tag(AppThemeMode.dark)
                }
            }

            Section(loc.t("SecRegionTitle")) {
                Picker(loc.t("LabelRegion"), selection: Binding(
                    get: { vm.settings.region },
                    set: { vm.updateRegion($0) }
                )) {
                    ForEach(RegionOption.supported) { reg in
                        Text(reg.displayName(for: vm.settings.language)).tag(reg.code)
                    }
                }
            }

            Section(loc.t("SecStorageTitle")) {
                Toggle(loc.t("ChkAutoCleanup"), isOn: Binding(
                    get: { vm.settings.autoCleanupEnabled },
                    set: { vm.updateAutoCleanup(enabled: $0, retentionDays: vm.settings.retentionDays) }
                ))

                if vm.settings.autoCleanupEnabled {
                    Stepper(
                        loc.f("LabelKeepDaysFmt", vm.settings.retentionDays),
                        value: Binding(
                            get: { vm.settings.retentionDays },
                            set: { vm.updateAutoCleanup(enabled: vm.settings.autoCleanupEnabled, retentionDays: $0) }
                        ),
                        in: 3...180,
                        step: 3
                    )
                }

                Button(role: .none) {
                    vm.cleanCacheNow()
                } label: {
                    Label(loc.t("BtnCleanCacheNow"), systemImage: "sparkles")
                }
            }

            Section {
                HStack {
                    Text(loc.t("LabelVersion"))
                    Spacer()
                    Text("v\(AppInfo.version)")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                if let privacyURL = URL(string: AppInfo.privacyPolicyUrl) {
                    Link(destination: privacyURL) {
                        Label(loc.t("BtnPrivacyPolicy"), systemImage: "hand.raised.fill")
                    }
                }

                if let repoURL = URL(string: AppInfo.githubRepoUrl) {
                    Link(destination: repoURL) {
                        Label(loc.t("BtnSupportPage"), systemImage: "link")
                    }
                }
            } header: {
                Text(loc.t("SecAboutTitle"))
            } footer: {
                Text(loc.t("AboutDisclaimer"))
                    .padding(.top, 4)
            }
        }
        .navigationTitle(loc.t("SettingsHeader"))
    }
}
