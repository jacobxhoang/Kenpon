//
//  AidokuSettings.swift
//  Tachidoku
//
//  The aidoku settings, kept beside the app's own in Settings. Every option is persisted in
//  the state file and shown in the settings pages under More.
//

import Foundation

enum AppTheme: String, Codable, CaseIterable, Identifiable {
    case light
    case dark

    var id: String { rawValue }
    var title: String { self == .light ? "Light" : "Dark" }
}

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

enum AppearanceLayoutOption: String, Codable, CaseIterable, Identifiable {
    case standard
    case compact
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: return "Standard"
        case .compact: return "Compact"
        case .custom: return "Custom"
        }
    }
}

enum PinTitlesOption: String, Codable, CaseIterable, Identifiable {
    case none
    case unread
    case started
    case completed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "None"
        case .unread: return "With unread chapters"
        case .started: return "Started"
        case .completed: return "Completed"
        }
    }
}

enum LibraryUpdateInterval: String, Codable, CaseIterable, Identifiable {
    case never
    case twelveHours = "12hours"
    case daily
    case twoDays = "2days"
    case weekly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .never: return "Never"
        case .twelveHours: return "Every 12 hours"
        case .daily: return "Daily"
        case .twoDays: return "Every 2 days"
        case .weekly: return "Weekly"
        }
    }
}

enum SkipUpdateRule: String, Codable, CaseIterable, Identifiable {
    case hasUnread
    case completed
    case notStarted

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hasUnread: return "With unread chapters"
        case .completed: return "With completed status"
        case .notStarted: return "That haven't been read"
        }
    }
}

enum ReaderOrientationOption: String, Codable, CaseIterable, Identifiable {
    case device
    case portrait
    case landscape

    var id: String { rawValue }

    var title: String {
        switch self {
        case .device: return "Follow Device"
        case .portrait: return "Portrait"
        case .landscape: return "Landscape"
        }
    }
}

enum DoubleTapAnimationSpeedOption: String, Codable, CaseIterable, Identifiable {
    case none
    case normal
    case fast

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "No animation"
        case .normal: return "Normal"
        case .fast: return "Fast"
        }
    }

    /// Seconds the zoom animation takes, or nil for no animation.
    var animationDuration: TimeInterval? {
        switch self {
        case .none: return nil
        case .normal: return 0.5
        case .fast: return 0.25
        }
    }
}

enum ScaleTypeOption: String, Codable, CaseIterable, Identifiable {
    case fitScreen = "fit-screen"
    case stretch
    case fitWidth = "fit-width"
    case fitHeight = "fit-height"
    case originalSize = "original-size"
    case smartFit = "smart-fit"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fitScreen: return "Fit screen"
        case .stretch: return "Stretch"
        case .fitWidth: return "Fit width"
        case .fitHeight: return "Fit height"
        case .originalSize: return "Original size"
        case .smartFit: return "Smart fit"
        }
    }
}

enum ZoomStartPositionOption: String, Codable, CaseIterable, Identifiable {
    case automatic
    case left
    case right
    case center

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: return "Automatic"
        case .left: return "Left"
        case .right: return "Right"
        case .center: return "Center"
        }
    }
}

enum TapZoneInvertOption: String, Codable, CaseIterable, Identifiable {
    case none
    case horizontal
    case vertical
    case both

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "None"
        case .horizontal: return "Horizontal"
        case .vertical: return "Vertical"
        case .both: return "Both"
        }
    }

    var invertsHorizontal: Bool { self == .horizontal || self == .both }
    var invertsVertical: Bool { self == .vertical || self == .both }
}

enum ReaderHideThresholdOption: String, Codable, CaseIterable, Identifiable {
    case highest
    case high
    case low
    case lowest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .highest: return "Highest"
        case .high: return "High"
        case .low: return "Low"
        case .lowest: return "Lowest"
        }
    }

    /// Points scrolled before the reader controls hide; smaller hides sooner.
    var hideDistance: Double {
        switch self {
        case .highest: return 8
        case .high: return 18
        case .low: return 40
        case .lowest: return 70
        }
    }
}

enum DeleteAfterReadingOption: String, Codable, CaseIterable, Identifiable {
    case disabled
    case lastRead
    case secondToLast
    case thirdToLast
    case fourthToLast
    case fifthToLast

    var id: String { rawValue }

    var title: String {
        switch self {
        case .disabled: return "Disabled"
        case .lastRead: return "Last read chapter"
        case .secondToLast: return "Second to last read chapter"
        case .thirdToLast: return "Third to last read chapter"
        case .fourthToLast: return "Fourth to last read chapter"
        case .fifthToLast: return "Fifth to last read chapter"
        }
    }

    /// How many read chapters behind the one being finished the automatic delete looks back.
    /// Nil when automatic deleting is off.
    var slots: Int? {
        switch self {
        case .disabled: return nil
        case .lastRead: return 0
        case .secondToLast: return 1
        case .thirdToLast: return 2
        case .fourthToLast: return 3
        case .fifthToLast: return 4
        }
    }
}

enum ReaderTapZoneOption: String, Codable, CaseIterable, Identifiable {
    case automatic = "auto"
    case leftRight = "left-right"
    case lShaped = "l-shaped"
    case kindle = "kindle"
    case edge = "edge"
    case disabled = "disabled"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: return "Automatic"
        case .leftRight: return "Left / Right"
        case .lShaped: return "L-Shaped"
        case .kindle: return "Kindle"
        case .edge: return "Edge"
        case .disabled: return "Disabled"
        }
    }
}

/// The tap zone layouts shown in the reader's Tap zones screen.
enum ReaderTapZone: String, Codable, CaseIterable, Identifiable {
    case disabled
    case lShaped = "l-shaped"
    case rightAndLeft = "right-and-left"
    case edge
    case kindle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .disabled: return "Disabled"
        case .lShaped: return "L Shaped"
        case .rightAndLeft: return "Right And Left"
        case .edge: return "Edge"
        case .kindle: return "Kindle-ish"
        }
    }
}

enum UpscaleQualityOption: String, Codable, CaseIterable, Identifiable {
    case fast
    case best
    case waifu2x
    case waifuXL = "waifuxl"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fast: return "Fast"
        case .best: return "Best"
        case .waifu2x: return "Waifu2x"
        case .waifuXL: return "WaifuXL"
        }
    }
}

enum PagedLayoutOption: String, Codable, CaseIterable, Identifiable {
    case single
    case double
    case automatic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .single: return "Single Page"
        case .double: return "Double Page"
        case .automatic: return "Automatic"
        }
    }
}

enum AutoScrollPositionOption: String, Codable, CaseIterable, Identifiable {
    case left
    case right

    var id: String { rawValue }
    var title: String { self == .left ? "Left" : "Right" }
}

enum PillarboxOrientationOption: String, Codable, CaseIterable, Identifiable {
    case both
    case portrait
    case landscape

    var id: String { rawValue }

    var title: String {
        switch self {
        case .both: return "Both"
        case .portrait: return "Portrait"
        case .landscape: return "Landscape"
        }
    }
}

enum TextReaderStyleOption: String, Codable, CaseIterable, Identifiable {
    case paged
    case scroll

    var id: String { rawValue }
    var title: String { self == .paged ? "Paged" : "Scroll" }
}

enum ReaderTextThemeOption: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case sepia
    case dark
    case black

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .sepia: return "Sepia"
        case .dark: return "Dark"
        case .black: return "Black"
        }
    }
}

enum TextThemeAppearanceOption: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

enum DictionaryLookupGesture: String, Codable, CaseIterable, Identifiable {
    case singleTap = "single-tap"
    case longPress = "long-press"

    var id: String { rawValue }
    var title: String { self == .singleTap ? "Single Tap" : "Long Press" }
}

enum DictionaryDisplayModeOption: String, Codable, CaseIterable, Identifiable {
    case `default`
    case fullWidth

    var id: String { rawValue }

    var title: String {
        switch self {
        case .default: return "Default"
        case .fullWidth: return "Full Width"
        }
    }
}

enum DictionaryUpdateInterval: String, Codable, CaseIterable, Identifiable {
    case never
    case daily
    case weekly
    case monthly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .never: return "Never"
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        }
    }
}

/// A named library filter saved to the library's settings.
struct LibraryFilterGroup: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var sort: LibrarySort
    var filter: LibraryFilter
    var display: LibraryDisplayMode
}

struct AidokuSettings: Codable, Hashable {
    // Appearance
    var useSystemAppearance = true
    var appAppearance: AppTheme = .light
    /// Optional so settings saved before themes existed still decode.
    var appColorThemeName: String? = nil
    var pureBlackDarkMode: Bool? = nil
    var appearanceLayout: AppearanceLayoutOption = .standard
    var customPortraitRows = 3
    var customLandscapeRows = 5
    /// Optional so settings saved before these display choices existed still decode.
    var dateFormatName: String? = nil
    var timeFormatName: String? = nil
    var relativeTimestampsFlag: Bool? = nil
    var renderDescriptionImagesFlag: Bool? = nil

    var appColorTheme: MihonTheme {
        get { MihonTheme(rawValue: appColorThemeName ?? "") ?? .defaultTheme }
        set { appColorThemeName = newValue.rawValue }
    }

    var usesPureBlackDarkMode: Bool {
        get { pureBlackDarkMode ?? false }
        set { pureBlackDarkMode = newValue }
    }

    // Library
    var opensReaderView = false
    var resumeLastOpenedChapter = false
    var continueReadingOnReselect = true
    var unreadChapterBadges = true
    var downloadedChapterBadges = true
    var pinTitles: PinTitlesOption = .none
    var lockLibrary = false
    var lockHistoryTab = false
    var defaultCategory = ""
    var lockedCategories: [String] = []
    var showUncategorizedCategory = false
    var updateInterval: LibraryUpdateInterval = .daily
    var skipTitles: [String] = ["hasUnread", "completed", "notStarted"]
    var excludedUpdateCategories: [String] = []
    var backgroundRefresh = true
    var updateOnlyOnWifi = true
    var refreshMetadata = false
    var notifyNewChapters = false
    var filterGroups: [LibraryFilterGroup] = []

    // Reader
    var skipDuplicateChapters = false
    var markDuplicateChapters = false
    var downsampleImages = true
    var cropBorders = false
    var disableQuickActions = false
    var disableDoubleTap = false
    var liveText = true
    var hideBarsOnSwipe = false
    var readerOrientation: ReaderOrientationOption = .device
    var tapZone: ReaderTapZoneOption = .automatic
    var pagedTapZoneName: String? = nil
    var webtoonTapZoneName: String? = nil
    var showTapZonesOnStartFlag: Bool? = nil
    var invertTapZones = false
    var pagedTapZoneInvertName: String? = nil
    var webtoonTapZoneInvertName: String? = nil
    var animatePageTransitions = false
    var doubleTapAnimationSpeedName: String? = nil
    var showReadingModeOnStartFlag: Bool? = nil
    var loadAheadOnlyOnWiFiFlag: Bool? = nil
    var readerFullscreenFlag: Bool? = nil
    var flashOnPageChangeFlag: Bool? = nil
    var skipReadChaptersFlag: Bool? = nil
    var skipFilteredChaptersFlag: Bool? = nil
    var alwaysShowChapterTransitionFlag: Bool? = nil
    var readerScaleTypeName: String? = nil
    var zoomStartPositionName: String? = nil
    var autoZoomWideImagesFlag: Bool? = nil
    var panWideImagesFlag: Bool? = nil
    var cropBordersWebtoonFlag: Bool? = nil
    var splitWidePagesPagedFlag: Bool? = nil
    var splitWidePagesWebtoonFlag: Bool? = nil
    var rotateWidePagesPagedFlag: Bool? = nil
    var rotateWidePagesWebtoonFlag: Bool? = nil
    var webtoonSidePaddingValue: Double? = nil
    var hideMenuOnScrollSensitivityName: String? = nil
    var webtoonDoubleTapZoomFlag: Bool? = nil
    var webtoonDisableZoomOutFlag: Bool? = nil
    var upscaleImages = false
    var upscaleMaxHeight = 1000
    var upscaleQuality: UpscaleQualityOption = .fast
    var pagesToPreload = 6
    var pagedPageLayout: PagedLayoutOption = .single
    var pagedPageOffset = false
    var splitWideImages = false
    var reverseSplitOrder = false
    var verticalInfiniteScroll = true
    var autoScroll = true
    var autoScrollSpeed = 5
    var autoScrollPosition: AutoScrollPositionOption = .right
    var pillarbox = false
    var pillarboxAmount = 10
    var pillarboxOrientation: PillarboxOrientationOption = .both
    var textReaderStyle: TextReaderStyleOption = .paged
    var textFontFamily = "System"
    var textFontSize = 16
    var textLineSpacing = 4
    var textHorizontalPadding = 16
    var textTheme: ReaderTextThemeOption = .system
    var textThemeAppearance: TextThemeAppearanceOption = .system

    // Dictionary
    var dictionaryEnabled = true
    var lookupGesture: DictionaryLookupGesture = .singleTap
    var dictionaryUpdateInterval: DictionaryUpdateInterval = .never
    var textOverlayMode = false
    var restrictOCRLanguages = false
    var restrictedOCRLanguages: [String] = []
    var overlayPadding = 5.0
    var overlayTextScaleMultiplier = 1.0
    var dictionaryDisplayMode: DictionaryDisplayModeOption = .default
    var popupWidth = 320.0
    var popupHeight = 350.0

    // Downloads
    var downloadOnlyOnWifi = false
    var deleteDownloadAfterReading = false
    var compressDownloads = true
    var backgroundDownloading = true
    var removeAfterMarkedAsReadFlag: Bool? = nil
    var deleteAfterReadingOptionName: String? = nil
    var allowDeleteBookmarkedChaptersFlag: Bool? = nil
    var excludedDownloadCategoriesList: [String]? = nil
    var downloadNewChaptersGloballyFlag: Bool? = nil
    var autoDownloadWhileReadingCountValue: Int? = nil

    // Automatic backups
    var autoBackupLibraryEntries = true
    var autoBackupChapters = true
    var autoBackupTracking = true
    var autoBackupHistory = true
    var autoBackupCategories = true
    var autoBackupReadingSessions = true
    var autoBackupVocabulary = true
    var autoBackupUpdates = false
    var autoBackupSettings = true
    var autoBackupSourceLists = true
    var autoBackupSensitiveSettings = false

    // Advanced
    var logServer = ""

    var pagedTapZone: ReaderTapZone {
        get { ReaderTapZone(rawValue: pagedTapZoneName ?? "") ?? .lShaped }
        set { pagedTapZoneName = newValue.rawValue }
    }

    var webtoonTapZone: ReaderTapZone {
        get { ReaderTapZone(rawValue: webtoonTapZoneName ?? "") ?? .disabled }
        set { webtoonTapZoneName = newValue.rawValue }
    }

    var showsTapZonesOnStart: Bool {
        get { showTapZonesOnStartFlag ?? true }
        set { showTapZonesOnStartFlag = newValue }
    }

    var pagedTapZoneInvert: TapZoneInvertOption {
        get {
            if let name = pagedTapZoneInvertName, let value = TapZoneInvertOption(rawValue: name) {
                return value
            }
            return invertTapZones ? .both : .none
        }
        set {
            pagedTapZoneInvertName = newValue.rawValue
        }
    }

    var webtoonTapZoneInvert: TapZoneInvertOption {
        get {
            if let name = webtoonTapZoneInvertName, let value = TapZoneInvertOption(rawValue: name) {
                return value
            }
            return invertTapZones ? .both : .none
        }
        set {
            webtoonTapZoneInvertName = newValue.rawValue
        }
    }

    var doubleTapAnimationSpeed: DoubleTapAnimationSpeedOption {
        get { DoubleTapAnimationSpeedOption(rawValue: doubleTapAnimationSpeedName ?? "") ?? .normal }
        set { doubleTapAnimationSpeedName = newValue.rawValue }
    }

    var showsReadingModeOnStart: Bool {
        get { showReadingModeOnStartFlag ?? true }
        set { showReadingModeOnStartFlag = newValue }
    }

    var loadsAheadOnlyOnWifi: Bool {
        get { loadAheadOnlyOnWiFiFlag ?? true }
        set { loadAheadOnlyOnWiFiFlag = newValue }
    }

    var isReaderFullscreen: Bool {
        get { readerFullscreenFlag ?? true }
        set { readerFullscreenFlag = newValue }
    }

    var flashesOnPageChange: Bool {
        get { flashOnPageChangeFlag ?? false }
        set { flashOnPageChangeFlag = newValue }
    }

    var skipsReadChapters: Bool {
        get { skipReadChaptersFlag ?? false }
        set { skipReadChaptersFlag = newValue }
    }

    var skipsFilteredChapters: Bool {
        get { skipFilteredChaptersFlag ?? true }
        set { skipFilteredChaptersFlag = newValue }
    }

    var alwaysShowsChapterTransition: Bool {
        get { alwaysShowChapterTransitionFlag ?? true }
        set { alwaysShowChapterTransitionFlag = newValue }
    }

    var readerScaleType: ScaleTypeOption {
        get { ScaleTypeOption(rawValue: readerScaleTypeName ?? "") ?? .fitScreen }
        set { readerScaleTypeName = newValue.rawValue }
    }

    var zoomStartPosition: ZoomStartPositionOption {
        get { ZoomStartPositionOption(rawValue: zoomStartPositionName ?? "") ?? .automatic }
        set { zoomStartPositionName = newValue.rawValue }
    }

    var zoomsIntoWideImages: Bool {
        get { autoZoomWideImagesFlag ?? true }
        set { autoZoomWideImagesFlag = newValue }
    }

    var pansWideImages: Bool {
        get { panWideImagesFlag ?? true }
        set { panWideImagesFlag = newValue }
    }

    var cropsWebtoonBorders: Bool {
        get { cropBordersWebtoonFlag ?? false }
        set { cropBordersWebtoonFlag = newValue }
    }

    var splitsWidePagesPaged: Bool {
        get { splitWidePagesPagedFlag ?? splitWideImages }
        set { splitWidePagesPagedFlag = newValue }
    }

    var splitsWidePagesWebtoon: Bool {
        get { splitWidePagesWebtoonFlag ?? splitWideImages }
        set { splitWidePagesWebtoonFlag = newValue }
    }

    var rotatesWidePagesPaged: Bool {
        get { rotateWidePagesPagedFlag ?? false }
        set { rotateWidePagesPagedFlag = newValue }
    }

    var rotatesWidePagesWebtoon: Bool {
        get { rotateWidePagesWebtoonFlag ?? false }
        set { rotateWidePagesWebtoonFlag = newValue }
    }

    var webtoonSidePadding: Double {
        get { min(max(webtoonSidePaddingValue ?? 0, 0), 50) }
        set { webtoonSidePaddingValue = min(max(newValue, 0), 50) }
    }

    var hideMenuOnScrollSensitivity: ReaderHideThresholdOption {
        get { ReaderHideThresholdOption(rawValue: hideMenuOnScrollSensitivityName ?? "") ?? .low }
        set { hideMenuOnScrollSensitivityName = newValue.rawValue }
    }

    var allowsWebtoonDoubleTapZoom: Bool {
        get { webtoonDoubleTapZoomFlag ?? true }
        set { webtoonDoubleTapZoomFlag = newValue }
    }

    var disablesWebtoonZoomOut: Bool {
        get { webtoonDisableZoomOutFlag ?? false }
        set { webtoonDisableZoomOutFlag = newValue }
    }

    var removesAfterMarkedAsRead: Bool {
        get { removeAfterMarkedAsReadFlag ?? false }
        set { removeAfterMarkedAsReadFlag = newValue }
    }

    var deleteAfterReadingOption: DeleteAfterReadingOption {
        get {
            if let name = deleteAfterReadingOptionName,
               let option = DeleteAfterReadingOption(rawValue: name) {
                return option
            }
            return deleteDownloadAfterReading ? .lastRead : .disabled
        }
        set {
            deleteAfterReadingOptionName = newValue.rawValue
            deleteDownloadAfterReading = newValue != .disabled
        }
    }

    var allowsDeletingBookmarkedChapters: Bool {
        get { allowDeleteBookmarkedChaptersFlag ?? false }
        set { allowDeleteBookmarkedChaptersFlag = newValue }
    }

    var excludedDownloadCategories: [String] {
        get { excludedDownloadCategoriesList ?? [] }
        set { excludedDownloadCategoriesList = newValue.isEmpty ? nil : newValue }
    }

    var downloadsNewChaptersGlobally: Bool {
        get { downloadNewChaptersGloballyFlag ?? false }
        set { downloadNewChaptersGloballyFlag = newValue }
    }

    var autoDownloadWhileReading: Int {
        get { autoDownloadWhileReadingCountValue ?? 0 }
        set { autoDownloadWhileReadingCountValue = max(newValue, 0) }
    }

    var displayDateFormat: DisplayDateFormat {
        get { DisplayDateFormat(rawValue: dateFormatName ?? "") ?? .default }
        set { dateFormatName = newValue.rawValue }
    }

    var displayTimeFormat: DisplayTimeFormat {
        get { DisplayTimeFormat(rawValue: timeFormatName ?? "") ?? .followLanguage }
        set { timeFormatName = newValue.rawValue }
    }

    var usesRelativeTimestamps: Bool {
        get { relativeTimestampsFlag ?? true }
        set { relativeTimestampsFlag = newValue }
    }

    var rendersImagesInDescriptions: Bool {
        get { renderDescriptionImagesFlag ?? true }
        set { renderDescriptionImagesFlag = newValue }
    }
}
