//
//  AidokuSettingsView.swift
//  Tachidoku
//
//  The settings pages: Appearance, Library, Reader, Dictionaries, Tracking, Advanced,
//  About, Source Lists and Downloads.
//

import SwiftUI
import UIKit

private extension View {
    /// The settings pages share one saving habit: every change is written to the state file.
    func settingsForm() -> some View {
        self
            .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Appearance

struct AppearanceSettingsView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @State private var showsDefaultTabChooser = false

    /// The default tab choices offered: the last opened tab, then every tab shown.
    private var defaultOptions: [DefaultTab] {
        var options: [DefaultTab] = [.lastOpened]
        for tab in AppTab.normalized(store.settings.tabs) {
            let option = DefaultTab(tab: tab)
            if !options.contains(option) { options.append(option) }
        }
        if !options.contains(store.settings.defaultTab), store.settings.defaultTab.tab != nil {
            options.append(store.settings.defaultTab)
        }
        return options
    }

    var body: some View {
        Form {
            Group {
            Section("Theme") {
                Picker("Theme", selection: appearanceMode) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .accessibilityLabel("Theme")
            }

            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(MihonTheme.allCases) { option in
                            themeCard(option)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .listRowInsets(EdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0))
                .listRowBackground(Color.clear)
            }

            Section {
                Toggle(
                    "Pure black dark mode",
                    isOn: Binding(
                        get: { store.settings.aidoku.usesPureBlackDarkMode },
                        set: { value in
                            withAnimation(.easeInOut(duration: 0.25)) {
                                store.settings.aidoku.usesPureBlackDarkMode = value
                            }
                        }
                    )
                )
            }

            Section("Layout") {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(AppearanceLayoutOption.allCases) { option in
                        nativeLayoutOption(option)
                    }
                }
                .padding(.vertical, 8)

                if store.settings.aidoku.appearanceLayout == .custom {
                    Stepper(
                        "Portrait Rows: \(store.settings.aidoku.customPortraitRows)",
                        value: Binding(
                            get: { store.settings.aidoku.customPortraitRows },
                            set: { store.settings.aidoku.customPortraitRows = $0 }
                        ),
                        in: 1...15
                    )
                    Stepper(
                        "Landscape Rows: \(store.settings.aidoku.customLandscapeRows)",
                        value: Binding(
                            get: { store.settings.aidoku.customLandscapeRows },
                            set: { store.settings.aidoku.customLandscapeRows = $0 }
                        ),
                        in: 1...15
                    )
                }
            }

            Section("Display") {
                NavigationLink {
                    AppearanceDateFormatsView()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Date format")
                        Text(store.settings.aidoku.displayDateFormat.menuTitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                NavigationLink {
                    AppearanceTimeFormatsView()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Time format")
                        Text(store.settings.aidoku.displayTimeFormat.menuTitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Toggle(
                    isOn: Binding(
                        get: { store.settings.aidoku.usesRelativeTimestamps },
                        set: { store.settings.aidoku.usesRelativeTimestamps = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Relative timestamps")
                        Text("\"Today\" instead of \"12/27/26\"")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Toggle(
                    "Render images in manga descriptions",
                    isOn: Binding(
                        get: { store.settings.aidoku.rendersImagesInDescriptions },
                        set: { store.settings.aidoku.rendersImagesInDescriptions = $0 }
                    )
                )
            }

            Section {
                NavigationLink {
                    CustomizeTabsView()
                } label: {
                    LabeledContent {
                        Text("\(AppTab.normalized(store.settings.tabs).count)")
                    } label: {
                        Label("Customize Tabs", systemImage: "rectangle.3.group")
                    }
                }
                Button {
                    showsDefaultTabChooser = true
                } label: {
                    LabeledContent {
                        Text(store.settings.defaultTab.title)
                    } label: {
                        Label("Default Tab", systemImage: "rectangle.stack")
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
            }
            }
            .themedListRow()
        }
        .listStyle(.insetGrouped)
        .themedScreenBackground()
        .navigationTitle("Appearance")
        .settingsForm()
        .onChange(of: store.settings) { store.save() }
        .sheet(isPresented: $showsDefaultTabChooser) {
            DefaultTabChooser(
                options: defaultOptions,
                selection: store.settings.defaultTab,
                onSelect: { option in
                    store.settings.defaultTab = option
                    store.save()
                    showsDefaultTabChooser = false
                },
                onCancel: { showsDefaultTabChooser = false }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
            .presentationBackground(.regularMaterial)
        }
    }

    private var appearanceMode: Binding<AppearanceMode> {
        Binding(
            get: {
                if store.settings.aidoku.useSystemAppearance { return .system }
                return store.settings.aidoku.appAppearance == .dark ? .dark : .light
            },
            set: { mode in
                withAnimation(.easeInOut(duration: 0.25)) {
                    switch mode {
                    case .system:
                        store.settings.aidoku.useSystemAppearance = true
                    case .light:
                        store.settings.aidoku.useSystemAppearance = false
                        store.settings.aidoku.appAppearance = .light
                    case .dark:
                        store.settings.aidoku.useSystemAppearance = false
                        store.settings.aidoku.appAppearance = .dark
                    }
                }
            }
        )
    }

    private func themeCard(_ option: MihonTheme) -> some View {
        let selected = store.settings.aidoku.appColorTheme == option
        let dark = colorScheme == .dark
        let base = option.palette(dark: dark)
        let palette = dark && store.settings.aidoku.usesPureBlackDarkMode ? base.pureBlack : base

        return Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                store.settings.aidoku.appColorTheme = option
            }
        } label: {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.background)
                        .frame(width: 96, height: 156)
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(
                                    selected ? theme.primary : Color(uiColor: .separator),
                                    lineWidth: selected ? 2 : 1
                                )
                        }
                        .overlay(alignment: .topLeading) {
                            themePreview(palette)
                                .padding(10)
                        }

                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(palette.onPrimary, palette.primary)
                            .padding(6)
                    }
                }

                Text(option.title)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: 100)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.title)
        .accessibilityValue(selected ? "Selected" : "Not selected")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func themePreview(_ palette: AppThemePalette) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(palette.surfaceVariant)
                .frame(width: 52, height: 10)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(palette.primary)
                        .frame(width: 18, height: 10)
                        .opacity(0.9)
                }

            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.surfaceContainer)
                .frame(width: 40, height: 66)
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 0) {
                        Rectangle().fill(palette.secondary)
                        Rectangle().fill(palette.primary)
                    }
                    .frame(width: 20, height: 12)
                    .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                    .padding(7)
                }

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                Circle()
                    .fill(palette.primary)
                    .frame(width: 14, height: 14)
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(palette.surfaceVariant)
                    .frame(width: 38, height: 10)
            }
        }
        .frame(width: 70, height: 128, alignment: .leading)
    }

    private func nativeLayoutOption(_ option: AppearanceLayoutOption) -> some View {
        let selected = store.settings.aidoku.appearanceLayout == option
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                store.settings.aidoku.appearanceLayout = option
            }
        } label: {
            VStack(spacing: 8) {
                layoutPreview(option, selected: selected)
                    .frame(width: 54, height: 98)

                Text(option.title)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.title)
        .accessibilityValue(selected ? "Selected" : "Not selected")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    @ViewBuilder
    private func layoutPreview(_ option: AppearanceLayoutOption, selected: Bool) -> some View {
        let border = selected ? theme.primary : Color(uiColor: .separator)
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(border, lineWidth: selected ? 2 : 1)
            .overlay {
                switch option {
                case .standard:
                    layoutGridPreview(columns: 2, rows: 3)
                case .compact:
                    layoutGridPreview(columns: 3, rows: 4)
                case .custom:
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(selected ? theme.primary : Color(uiColor: .secondaryLabel))
                }
            }
            .padding(1)
    }

    private func layoutGridPreview(columns: Int, rows: Int) -> some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 4) {
                ForEach(0..<rows, id: \.self) { _ in
                    HStack(spacing: 4) {
                        ForEach(0..<columns, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                .fill(Color(uiColor: .tertiarySystemFill))
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
            .padding(8)

            LinearGradient(
                colors: [
                    theme.surfaceContainer.opacity(0),
                    theme.surfaceContainer,
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 22)
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
    }

}

struct LibrarySettingsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        Form {
            Group {
            Section {
                Toggle("Open Reader View", isOn: $store.settings.aidoku.opensReaderView)
                Toggle("Unread Chapter Badges", isOn: $store.settings.aidoku.unreadChapterBadges)
                Toggle("Downloaded Chapter Badges", isOn: $store.settings.aidoku.downloadedChapterBadges)
                Picker("Pin Titles", selection: $store.settings.aidoku.pinTitles) {
                    ForEach(PinTitlesOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
            } footer: {
                Text("Open Reader View goes straight to the last chapter read from the library.")
            }

            Section {
                Toggle("Lock Library", isOn: $store.settings.aidoku.lockLibrary)
                Toggle("Lock History Tab", isOn: $store.settings.aidoku.lockHistoryTab)
            }

            Section("Categories") {
                NavigationLink {
                    CategoriesView()
                } label: {
                    Label("Categories", systemImage: "square.stack")
                }
                Picker("Default Category", selection: $store.settings.aidoku.defaultCategory) {
                    Text("Always Ask").tag("")
                    Text("None").tag("none")
                    ForEach(store.categories) { category in
                        Text(category.name).tag(category.id)
                    }
                }
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Library")
        .settingsForm()
        .onChange(of: store.settings) { store.save() }
    }
}

// MARK: - Reader

struct ReaderSettingsView: View {
    @Environment(AppStore.self) private var store

    private var backgroundOptions: [ReaderBackground] {
        [.black, .dim, .white, .system, .auto]
    }

    private func binding<T>(_ get: @escaping () -> T, _ set: @escaping (T) -> Void) -> Binding<T> {
        Binding(get: get, set: set)
    }

    var body: some View {
        @Bindable var store = store
        Form {
            Group {
            Section {
                Picker("Default reading mode", selection: $store.settings.readingMode) {
                    ForEach(ReadingMode.allCases) { option in
                        Text(option.settingsTitle).tag(option)
                    }
                }
                Picker("Double tap animation speed", selection: binding(
                    { store.settings.aidoku.doubleTapAnimationSpeed },
                    { store.settings.aidoku.doubleTapAnimationSpeed = $0 }
                )) {
                    ForEach(DoubleTapAnimationSpeedOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Toggle("Show reading mode", isOn: binding(
                    { store.settings.aidoku.showsReadingModeOnStart },
                    { store.settings.aidoku.showsReadingModeOnStart = $0 }
                ))
                Toggle("Show tap zones overlay", isOn: binding(
                    { store.settings.aidoku.showsTapZonesOnStart },
                    { store.settings.aidoku.showsTapZonesOnStart = $0 }
                ))
                Toggle("Animate page transitions", isOn: binding(
                    { store.settings.aidoku.animatePageTransitions },
                    { store.settings.aidoku.animatePageTransitions = $0 }
                ))
                Toggle("Load ahead only on Wi-Fi", isOn: binding(
                    { store.settings.aidoku.loadsAheadOnlyOnWifi },
                    { store.settings.aidoku.loadsAheadOnlyOnWifi = $0 }
                ))
                Toggle("Auto Webtoon Mode", isOn: $store.settings.autoWebtoonMode)
                Toggle("Downsample Images", isOn: $store.settings.aidoku.downsampleImages)
            } header: {
                Text("Reader")
            }

            Section("Display") {
                Picker("Default rotation", selection: $store.settings.aidoku.readerOrientation) {
                    ForEach(ReaderOrientationOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Picker("Background color", selection: $store.settings.readerBackground) {
                    ForEach(backgroundOptions) { option in
                        Text(option.title).tag(option)
                    }
                }
                Toggle("Fullscreen", isOn: binding(
                    { store.settings.aidoku.isReaderFullscreen },
                    { store.settings.aidoku.isReaderFullscreen = $0 }
                ))
                Toggle("Keep screen on", isOn: $store.settings.keepScreenOn)
                Toggle("Show page number", isOn: $store.settings.showPageNumber)
            }

            Section("Reading") {
                Toggle("Skip chapters marked read", isOn: binding(
                    { store.settings.aidoku.skipsReadChapters },
                    { store.settings.aidoku.skipsReadChapters = $0 }
                ))
                Toggle("Skip filtered chapters", isOn: binding(
                    { store.settings.aidoku.skipsFilteredChapters },
                    { store.settings.aidoku.skipsFilteredChapters = $0 }
                ))
                Toggle("Skip duplicate chapters", isOn: binding(
                    { store.settings.aidoku.skipDuplicateChapters },
                    { store.settings.aidoku.skipDuplicateChapters = $0 }
                ))
                Toggle("Always show chapter transition", isOn: binding(
                    { store.settings.aidoku.alwaysShowsChapterTransition },
                    { store.settings.aidoku.alwaysShowsChapterTransition = $0 }
                ))
            }

            Section("Paged") {
                NavigationLink {
                    TapZoneSettingsView(initialMode: .paged)
                } label: {
                    LabeledContent("Tap zones") {
                        Text(store.settings.aidoku.pagedTapZone.title)
                    }
                }
                Picker("Invert tap zones", selection: binding(
                    { store.settings.aidoku.pagedTapZoneInvert },
                    { store.settings.aidoku.pagedTapZoneInvert = $0 }
                )) {
                    ForEach(TapZoneInvertOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Picker("Scale type", selection: binding(
                    { store.settings.aidoku.readerScaleType },
                    { store.settings.aidoku.readerScaleType = $0 }
                )) {
                    ForEach(ScaleTypeOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Picker("Zoom start position", selection: binding(
                    { store.settings.aidoku.zoomStartPosition },
                    { store.settings.aidoku.zoomStartPosition = $0 }
                )) {
                    ForEach(ZoomStartPositionOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Toggle("Crop borders", isOn: binding(
                    { store.settings.aidoku.cropBorders },
                    { store.settings.aidoku.cropBorders = $0 }
                ))
                Toggle("Automatically zoom into wide images", isOn: binding(
                    { store.settings.aidoku.zoomsIntoWideImages },
                    { store.settings.aidoku.zoomsIntoWideImages = $0 }
                ))
                Toggle("Pan wide images", isOn: binding(
                    { store.settings.aidoku.pansWideImages },
                    { store.settings.aidoku.pansWideImages = $0 }
                ))
                Toggle("Split wide pages", isOn: binding(
                    { store.settings.aidoku.splitsWidePagesPaged },
                    { newValue in
                        store.settings.aidoku.splitsWidePagesPaged = newValue
                        if newValue { store.settings.aidoku.rotatesWidePagesPaged = false }
                    }
                ))
                Toggle("Rotate wide pages to fit", isOn: binding(
                    { store.settings.aidoku.rotatesWidePagesPaged },
                    { newValue in
                        store.settings.aidoku.rotatesWidePagesPaged = newValue
                        if newValue { store.settings.aidoku.splitsWidePagesPaged = false }
                    }
                ))
                Stepper(
                    "Pages to Preload: \(store.settings.aidoku.pagesToPreload)",
                    value: $store.settings.aidoku.pagesToPreload,
                    in: 1...10
                )
                Picker("Page Layout", selection: $store.settings.aidoku.pagedPageLayout) {
                    ForEach(PagedLayoutOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
            }

            Section("Long strip") {
                NavigationLink {
                    TapZoneSettingsView(initialMode: .webtoon)
                } label: {
                    LabeledContent("Tap zones") {
                        Text(store.settings.aidoku.webtoonTapZone.title)
                    }
                }
                Picker("Invert tap zones", selection: binding(
                    { store.settings.aidoku.webtoonTapZoneInvert },
                    { store.settings.aidoku.webtoonTapZoneInvert = $0 }
                )) {
                    ForEach(TapZoneInvertOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Side padding")
                        Spacer()
                        Text("\(Int(store.settings.aidoku.webtoonSidePadding))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(
                        value: binding<Double>(
                            { store.settings.aidoku.webtoonSidePadding },
                            { store.settings.aidoku.webtoonSidePadding = $0.rounded() }
                        ),
                        in: 0...50,
                        step: 1
                    )
                }
                Picker("Sensitivity for hiding menu on scroll", selection: binding(
                    { store.settings.aidoku.hideMenuOnScrollSensitivity },
                    { store.settings.aidoku.hideMenuOnScrollSensitivity = $0 }
                )) {
                    ForEach(ReaderHideThresholdOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Toggle("Crop borders", isOn: binding(
                    { store.settings.aidoku.cropsWebtoonBorders },
                    { store.settings.aidoku.cropsWebtoonBorders = $0 }
                ))
                Toggle("Split wide pages", isOn: binding(
                    { store.settings.aidoku.splitsWidePagesWebtoon },
                    { newValue in
                        store.settings.aidoku.splitsWidePagesWebtoon = newValue
                        if newValue { store.settings.aidoku.rotatesWidePagesWebtoon = false }
                    }
                ))
                Toggle("Rotate wide pages to fit", isOn: binding(
                    { store.settings.aidoku.rotatesWidePagesWebtoon },
                    { newValue in
                        store.settings.aidoku.rotatesWidePagesWebtoon = newValue
                        if newValue { store.settings.aidoku.splitsWidePagesWebtoon = false }
                    }
                ))
                Toggle("Double tap to zoom", isOn: binding(
                    { store.settings.aidoku.allowsWebtoonDoubleTapZoom },
                    { store.settings.aidoku.allowsWebtoonDoubleTapZoom = $0 }
                ))
                Toggle("Disable zoom out", isOn: binding(
                    { store.settings.aidoku.disablesWebtoonZoomOut },
                    { store.settings.aidoku.disablesWebtoonZoomOut = $0 }
                ))
                Toggle("Infinite Vertical Scroll", isOn: $store.settings.aidoku.verticalInfiniteScroll)
            }

            Section {
                Toggle("Upscale Images (Experimental)", isOn: $store.settings.aidoku.upscaleImages)
                NavigationLink {
                    UpscalingModelsView()
                } label: {
                    Label("Upscaling Details", systemImage: "sparkles")
                }
                Stepper(
                    "Upscale Max Image Height: \(store.settings.aidoku.upscaleMaxHeight)",
                    value: $store.settings.aidoku.upscaleMaxHeight,
                    in: 200...4000,
                    step: 100
                )
                .disabled(!store.settings.aidoku.upscaleImages)
                Picker("Upscale Quality", selection: $store.settings.aidoku.upscaleQuality) {
                    ForEach(UpscaleQualityOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .disabled(!store.settings.aidoku.upscaleImages)
            } header: {
                Text("Upscaling")
            } footer: {
                Text("Pages shorter than the max height are enlarged on device, up to 4×. Fast and Best use interpolation; Waifu2x and WaifuXL run bundled Core ML models on device, one page at a time. Downsampling still shrinks large pages.")
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Reader")
        .settingsForm()
        .onChange(of: store.settings) { store.save() }
        .onChange(of: store.settings.aidoku.pagedPageLayout) { _, layout in
            let doublePage = layout != .single
            if store.settings.doublePage != doublePage {
                store.settings.doublePage = doublePage
            }
        }
    }
}

private struct UpscalingModelsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        Form {
            Group {
            Section {
                Text("Pages shorter than the max height are enlarged on device. Fast uses smooth interpolation and Best uses Lanczos resampling through Core Image. Waifu2x is the 2× anime upscaler and WaifuXL is the 2× Real-ESRGAN upscaler; both run as Core ML models on device, one page at a time, and take a moment on the first page while the model loads.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Built-in upscaling")
            }

            Section("Current") {
                LabeledContent("Upscaling", value: store.settings.aidoku.upscaleImages ? "On" : "Off")
                LabeledContent("Quality", value: store.settings.aidoku.upscaleQuality.title)
                LabeledContent("Max Image Height", value: "\(store.settings.aidoku.upscaleMaxHeight) px")
                LabeledContent("Downsample Images", value: store.settings.aidoku.downsampleImages ? "On" : "Off")
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Upscaling")
        .settingsForm()
    }
}

// MARK: - Dictionary

struct DictionarySettingsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        Form {
            Group {
            Section {
                Toggle("Dictionary Lookup", isOn: $store.settings.aidoku.dictionaryEnabled)
                NavigationLink {
                    DictionaryView()
                } label: {
                    LabeledContent("Dictionaries") {
                        Text("\(store.dictionary.dictionaries.count)")
                    }
                }
                NavigationLink {
                    VocabularyView()
                } label: {
                    LabeledContent("Vocabulary") {
                        Text("\(store.dictionary.vocabulary.count)")
                    }
                }
            } footer: {
                Text("Press and hold text on a page to select, copy or look it up.")
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Dictionaries")
        .settingsForm()
        .onChange(of: store.settings) { store.save() }
    }
}

private struct VocabularyView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            Group {
            if store.dictionary.vocabulary.isEmpty {
                ContentUnavailableView {
                    Label("No Saved Words", systemImage: "bookmark")
                } description: {
                    Text("Save a word from a lookup to see it here.")
                }
            }
            ForEach(store.dictionary.vocabulary) { entry in
                DictionaryEntryRow(entry: entry)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            store.dictionary.removeFromVocabulary(entry)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Vocabulary")
        .settingsForm()
    }
}

// MARK: - Tracking

struct TrackingSettingsView: View {
    @Environment(AppStore.self) private var store
    @State private var errorMessage: String?
    @State private var working: TrackerService?

    var body: some View {
        List {
            Group {
            Section {
                ForEach(TrackerService.allCases) { service in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(service.title)
                            Text(store.trackers.isSignedIn(service) ? "Signed in" : "Not signed in")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if store.trackers.isSignedIn(service) {
                            Button("Sign Out", role: .destructive) {
                                store.trackers.signOut(of: service)
                            }
                        } else {
                            Button("Sign In") {
                                signIn(service)
                            }
                            .disabled(working != nil)
                        }
                    }
                }
            } footer: {
                Text("Sign in to a tracker here, then link a title from its detail page to sync reading progress.")
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Tracking")
        .settingsForm()
        .alert(
            "Could not sign in",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { newValue in if !newValue { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func signIn(_ service: TrackerService) {
        working = service
        Task {
            do {
                try await store.trackers.signIn(to: service)
            } catch {
                errorMessage = UserFacingError.message(
                    for: error,
                    fallback: "Couldn't sign in. Check your connection and try again."
                )
            }
            working = nil
        }
    }
}

// MARK: - Advanced

struct AdvancedSettingsView: View {
    @Environment(AppStore.self) private var store
    @State private var pending: AdvancedAction?
    @State private var note: String?

    private enum AdvancedAction: Identifiable {
        case clearTracked, clearNetworkCache, clearHistory, clearExcludingLibrary, migrateHistory, resetSettings, reset

        var id: Int {
            switch self {
            case .clearTracked: return 1
            case .clearNetworkCache: return 2
            case .clearHistory: return 3
            case .clearExcludingLibrary: return 4
            case .migrateHistory: return 5
            case .resetSettings: return 6
            case .reset: return 7
            }
        }

        var title: String {
            switch self {
            case .clearTracked: return "Clear Tracked Manga"
            case .clearNetworkCache: return "Clear Network Cache"
            case .clearHistory: return "Clear Read History"
            case .clearExcludingLibrary: return "Clear History Excluding Library"
            case .migrateHistory: return "Migrate Chapter History"
            case .resetSettings: return "Reset Settings"
            case .reset: return "Reset"
            }
        }

        var message: String {
            switch self {
            case .clearTracked: return "This removes the tracker links kept for every title. Linked entries on the services stay."
            case .clearNetworkCache:
                let bytes = ImageStore.shared.diskUsage + Int64(URLCache.shared.currentDiskUsage)
                let size = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
                return "This action is irreversible. Cached network requests and images will be cleared.\n\nCache size: \(size)"
            case .clearHistory: return "Every title leaves the History list. Reading progress and read marks stay."
            case .clearExcludingLibrary: return "History entries for titles no longer in the library are removed."
            case .migrateHistory: return "Checks the reading history for entries that need moving to the current format."
            case .resetSettings: return "Every setting returns to its default. The library and reading progress stay."
            case .reset: return "The library, reading progress, history, categories and settings are all cleared."
            }
        }
    }

    private var logsText: String {
        var lines = ["Tachidoku diagnostics",
                     "Version: \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")",
                     "Build: \(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—")",
                     "Device: \(UIDevice.current.model)",
                     "iOS: \(ProcessInfo.processInfo.operatingSystemVersionString)",
                     "Extension runtime: \(ExtensionRuntime.shared.isBundled ? "Interpreter + embedded JVM" : "Interpreter")",
                     "Library titles: \(store.library.count)",
                     "History entries: \(store.history.count)",
                     "Downloads: \(store.downloads.summary)",
                     "Installed extensions: \(store.hostInstalled.count) host, \(store.extensionStore.extensions.count) local",
                     "Sources: \(store.sources.count) (\(store.scriptedSources.count) scripted)"]
        if let hostError = store.hostError { lines.append("Host error: \(hostError)") }
        if !store.scriptErrors.isEmpty { lines.append("Script errors: \(store.scriptErrors.joined(separator: "; "))") }
        let entries = AppLog.exportText()
        lines.append("")
        lines.append("— App log (\(entries.isEmpty ? "empty" : "oldest first")) —")
        lines.append(entries.isEmpty ? "(no entries)" : entries)
        return lines.joined(separator: "\n")
    }

    var body: some View {
        @Bindable var store = store
        Form {
            Group {
            Section("Logging") {
                ShareLink(item: logsText) {
                    Label("Export Logs", systemImage: "square.and.arrow.up")
                }
                NavigationLink {
                    LogsView(text: logsText)
                } label: {
                    Label("Display Logs", systemImage: "doc.text.magnifyingglass")
                }
                Button("Clear Logs", role: .destructive) {
                    AppLog.clear()
                    note = "Logs cleared."
                }
            }

            Section("Advanced") {
                Button("Clear Tracked Manga") { pending = .clearTracked }
                Button("Clear Network Cache") { pending = .clearNetworkCache }
                Button("Clear Read History") { pending = .clearHistory }
                Button("Clear History Excluding Library") { pending = .clearExcludingLibrary }
                Button("Migrate Chapter History") { pending = .migrateHistory }
                Button("Reset Settings", role: .destructive) { pending = .resetSettings }
                Button("Reset", role: .destructive) { pending = .reset }
            }

            if let note {
                Section {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Advanced")
        .settingsForm()
        .onChange(of: store.settings) { store.save() }
        .alert(
            pending?.title ?? "",
            isPresented: Binding(
                get: { pending != nil },
                set: { newValue in if !newValue { pending = nil } }
            ),
            presenting: pending
        ) { action in
            Button("Cancel", role: .cancel) { self.pending = nil }
            Button("Continue", role: action == .migrateHistory ? nil : .destructive) {
                run(action)
                self.pending = nil
            }
        } message: { action in
            Text(action.message)
        }
    }

    private func run(_ action: AdvancedAction) {
        switch action {
        case .clearTracked:
            store.clearTrackedManga()
            note = "Tracker links cleared."
        case .clearNetworkCache:
            Task {
                await store.clearNetworkCache()
                note = "Network cache cleared."
            }
        case .clearHistory:
            store.clearHistory()
            note = "Reading history cleared."
        case .clearExcludingLibrary:
            store.clearHistoryExcludingLibrary()
            note = "History entries outside the library cleared."
        case .migrateHistory:
            note = "Reading history is already up to date."
        case .resetSettings:
            store.resetSettings()
            note = "Settings reset."
        case .reset:
            store.resetAll()
            note = "Library, history and settings reset."
        }
    }
}

private struct LogsView: View {
    let text: String

    var body: some View {
        ScrollView {
            Text(text)
                .font(.system(.footnote, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
        }
        .themedScreenBackground()
        .navigationTitle("Logs")
        .settingsForm()
    }
}

// MARK: - About, Insights, Source Lists, Downloads

struct AboutSettingsView: View {
    var body: some View {
        Form {
            Group {
            Section("About") {
                LabeledContent("App", value: "Tachidoku")
                LabeledContent("Version", value: bundleValue("CFBundleShortVersionString"))
                LabeledContent("Build", value: bundleValue("CFBundleVersion"))
            }

            Section("Legal") {
                NavigationLink {
                    PrivacyPolicyView()
                } label: {
                    Label("Privacy Policy", systemImage: "hand.raised")
                }
                NavigationLink {
                    OpenSourceLicensesView()
                } label: {
                    Label("Open Source Licenses", systemImage: "doc.text")
                }
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("About")
        .settingsForm()
    }

    private func bundleValue(_ key: String) -> String {
        (Bundle.main.object(forInfoDictionaryKey: key) as? String) ?? "—"
    }
}

struct DownloadSettingsView: View {
    @Environment(AppStore.self) private var store

    private func binding<T>(_ get: @escaping () -> T, _ set: @escaping (T) -> Void) -> Binding<T> {
        Binding(get: get, set: set)
    }

    private var excludedCategoriesLabel: String {
        let ids = Set(store.settings.aidoku.excludedDownloadCategories)
        guard !ids.isEmpty else { return "None" }
        let names = store.categories.filter { ids.contains($0.id) }.map(\.name)
        guard !names.isEmpty else { return "None" }
        if names.count == 1 { return names[0] }
        return "\(names.count) categories"
    }

    var body: some View {
        @Bindable var store = store
        Form {
            Group {
            Section {
                Toggle("After manually marked as read", isOn: binding(
                    { store.settings.aidoku.removesAfterMarkedAsRead },
                    { store.settings.aidoku.removesAfterMarkedAsRead = $0 }
                ))
                Picker("After reading automatically delete", selection: binding(
                    { store.settings.aidoku.deleteAfterReadingOption },
                    { store.settings.aidoku.deleteAfterReadingOption = $0 }
                )) {
                    ForEach(DeleteAfterReadingOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                Toggle("Allow deleting bookmarked chapters", isOn: binding(
                    { store.settings.aidoku.allowsDeletingBookmarkedChapters },
                    { store.settings.aidoku.allowsDeletingBookmarkedChapters = $0 }
                ))
            } header: {
                Text("Delete chapters")
            }

            Section {
                Toggle("Download new chapters", isOn: binding(
                    { store.settings.aidoku.downloadsNewChaptersGlobally },
                    { store.settings.aidoku.downloadsNewChaptersGlobally = $0 }
                ))
                NavigationLink {
                    DownloadExcludedCategoriesView()
                } label: {
                    LabeledContent("Excluded categories") {
                        Text(excludedCategoriesLabel)
                    }
                }
            } header: {
                Text("Auto-download")
            }

            Section {
                Picker("Auto download while reading", selection: binding(
                    { store.settings.aidoku.autoDownloadWhileReading },
                    { store.settings.aidoku.autoDownloadWhileReading = $0 }
                )) {
                    Text("Disabled").tag(0)
                    Text("Next 2 unread chapters").tag(2)
                    Text("Next 3 unread chapters").tag(3)
                    Text("Next 5 unread chapters").tag(5)
                    Text("Next 10 unread chapters").tag(10)
                }
            } header: {
                Text("Download ahead")
            } footer: {
                Text("Only works if the current chapter + the next one are already downloaded.")
            }

            Section {
                Toggle("Parallel Downloads", isOn: $store.settings.parallelDownloads)
            } header: {
                Text("Downloads")
            } footer: {
                Text("Parallel downloads fetch two chapters at once; turn it off for a server that limits simultaneous requests.")
            }

            Section {
                NavigationLink {
                    DownloadsView()
                } label: {
                    LabeledContent("Downloaded Chapters") {
                        Text(store.downloads.summary)
                    }
                }
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Downloads")
        .settingsForm()
        .onChange(of: store.settings) { store.save() }
    }
}

private struct DownloadExcludedCategoriesView: View {
    @Environment(AppStore.self) private var store

    private func isExcluded(_ id: String) -> Bool {
        store.settings.aidoku.excludedDownloadCategories.contains(id)
    }

    private func toggle(_ id: String) {
        var ids = store.settings.aidoku.excludedDownloadCategories
        if let index = ids.firstIndex(of: id) {
            ids.remove(at: index)
        } else {
            ids.append(id)
        }
        store.settings.aidoku.excludedDownloadCategories = ids
        store.save()
    }

    var body: some View {
        List {
            Group {
                if store.categories.isEmpty {
                    ContentUnavailableView {
                        Label("No Categories", systemImage: "folder")
                    } description: {
                        Text("Categories you create in the library appear here.")
                    }
                } else {
                    Section {
                        ForEach(store.categories) { category in
                            Button {
                                toggle(category.id)
                            } label: {
                                HStack {
                                    Text(category.name)
                                        .foregroundStyle(.primary)
                                    Spacer(minLength: 8)
                                    if isExcluded(category.id) {
                                        Image(systemName: "checkmark")
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(.tint)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(category.name)
                            .accessibilityAddTraits(isExcluded(category.id) ? [.isSelected] : [])
                        }
                    } footer: {
                        Text("Entries in excluded categories are not automatically downloaded.")
                    }
                }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Excluded categories")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: store.settings) { store.save() }
    }
}
