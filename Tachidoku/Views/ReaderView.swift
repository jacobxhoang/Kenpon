//
//  ReaderView.swift
//  Yomu
//

import SwiftUI
import UIKit

/// One screenful of a chapter: a page on its own, or two side by side.
struct ReaderSpread: Identifiable {
    let id: String
    let pages: [PageRef]
    /// When a wide page is split in two, whether this is its left (0) or right (1) half.
    var splitHalf: Int? = nil

    init(id: String, pages: [PageRef], splitHalf: Int? = nil) {
        self.id = id
        self.pages = pages
        self.splitHalf = splitHalf
    }
}

/// One chapter in the webtoon scroll: the chapter and its pages, so the chapter after it
/// can sit below its last page under a divider naming it.
struct WebtoonSection: Identifiable {
    var chapter: Chapter
    var pages: [PageRef]

    var id: String { chapter.id }
}

struct ReaderView: View {
    let manga: Manga

    /// The chapter being read: it changes when the reader moves on to the next one.
    @State var chapter: Chapter

    @Environment(AppStore.self) var store
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) var scenePhase
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.appTheme) var theme

    @State var pages: [PageRef] = []
    @State var currentPageID: String?
    @State var mode: ReadingMode = .pagedLTR
    @State var automaticMode = false
    /// Webtoon mode was turned on for this title by Auto Webtoon Mode, not chosen as a default.
    @State var autoWebtoonOverride = false
    @State var doublePage = false
    /// In webtoon mode, carry on into the next chapter's pages below this one.
    @State var webtoonNextChapter = true
    /// Whether the tap zone diagram is shown for a moment when a chapter opens.
    @State var showsTapZoneHint = false
    /// Whether the reading mode name is shown for a moment when the reader first opens.
    @State var showsReadingModeHint = false
    @State var hasShownReadingModeHint = false
    /// Scroll distance gathered toward hiding the controls in the long strip.
    @State var webtoonScrollHideDistance: CGFloat = 0
    /// Which half of a split wide page the pager is on.
    @State var currentSplitHalf = 0
    /// A brief black flash over the page for e-ink displays.
    @State var showsEInkFlash = false
    @State var eInkFlashGeneration = 0
    /// The webtoon page zoomed in by a double tap, if any.
    @State var zoomedWebtoonPageID: String?
    @State var lastWebtoonTapDate = Date.distantPast
    @State var pendingWebtoonTapTask: Task<Void, Never>?
    /// The chapters shown in the webtoon scroll: the one being read first, then any next
    /// chapter's pages added below it.
    @State var webtoonFeed: [WebtoonSection] = []
    /// Bumped whenever the feed starts over, so a next chapter still loading does not land
    /// in a newer chapter's feed.
    @State var webtoonFeedGeneration = 0
    @State var loadingNextChapterID: String?
    @State var failedNextChapterID: String?
    @State var showChrome = true
    @State var isLoading = true
    /// The chapter being left while the next one loads after a swipe past the last page,
    /// shown on the chapter transition screen in paged modes.
    @State var chapterTransitionFrom: Chapter?
    @State var errorMessage: String?
    @State var preload: Task<Void, Never>?
    /// Loads the next chapter's page list and first images while near this chapter's end.
    @State var nextChapterPreload: Task<Void, Never>?
    @State var preloadedNextChapterID: String?
    /// Loads the previous chapter's page list and last images while near this chapter's start.
    @State var previousChapterPreload: Task<Void, Never>?
    @State var preloadedPreviousChapterID: String?
    /// The follow-up chapters ask made after a cached list was shown, cancelled with the reader.
    @State var chapterRefreshTask: Task<Void, Never>?
    /// Works out the page widths just ahead of the reader, a window at a time.
    @State var aspectsTask: Task<Void, Never>?
    /// In webtoon mode, pages advance on their own while this is on.
    @State var autoScroll = false
    @State var autoScrollTask: Task<Void, Never>?

    /// The title's chapters, for the way on from the last page. Empty when it could not be read.
    @State var chapters: [Chapter] = []
    /// The same chapters in reading order, sorted once when the list arrives instead of on
    /// every next-chapter check.
    @State var orderedChapters: [Chapter] = []
    @State var didLoadOnce = false
    /// Bumped for each chapter opened: an answer for the chapter left behind never lands in
    /// the one now on screen.
    @State var loadGeneration = 0

    /// Width over height of a page's image, once it has loaded.
    @State var aspect: [String: CGFloat] = [:]
    /// Whether the swipe in progress began on a chapter transition page, so only a swipe
    /// carried past that page changes chapter.
    @State var swipeTracking = false
    @State var swipeBeganOnTransition = false
    @State var swipeBeganOnPreviousTransition = false
    /// Opening a chapter to read it from its last page (going back to the previous chapter).
    @State var pendingOpenAtEnd = false
    @State var autoBackgroundIsLight = false
    /// Spreads zoomed in by auto-zoom, pinch or double tap. Only the spread on screen
    /// locks the pager, so a wide page loading beside it cannot stop it being swiped to.
    @State var zoomedSpreadIDs: Set<String> = []
    var isZoomed: Bool {
        guard let id = currentPagedSpread?.id else { return false }
        return zoomedSpreadIDs.contains(id)
    }
    @State var viewSize: CGSize = .zero
    /// The title's chapter list, opened to move to another chapter without leaving the page.
    @State var showsChapters = false
    /// The quick settings sheet behind the gear in the bottom bar.
    @State var showsSettings = false
    /// Whether the brightness slider is open beneath the reader's top bar.
    @State var showsBrightness = false
    /// How far the reader has been dragged in from the left edge to go back to the page
    /// it was opened from.
    @State var edgeSwipeOffset: CGFloat = 0
    @State var edgeSwipeDismissing = false

    /// When the chapter came on screen. The time until it leaves, or the app goes behind another,
    /// is added to the reading statistics.
    @State var readingSince = Date()

    init(manga: Manga, chapter: Chapter) {
        self.manga = manga
        _chapter = State(initialValue: chapter)
    }


    /// The colour behind the page, as the reader settings ask for it.
    var readerBackground: Color {
        switch store.settings.readerBackground {
        case .system: return colorScheme == .dark ? .black : .white
        case .black: return .black
        case .dim: return Color(white: 0.16)
        case .white: return .white
        case .auto: return autoBackgroundIsLight ? .white : .black
        }
    }

    /// What sits on the page rather than on a bar: it has to contrast with the background.
    var ink: Color {
        let lightBackground = store.settings.readerBackground == .white
            || (store.settings.readerBackground == .system && colorScheme == .light)
            || (store.settings.readerBackground == .auto && autoBackgroundIsLight)
        return lightBackground ? .black : .white
    }

    var autoBackgroundKey: String {
        "\(currentPageID ?? "")|\(store.settings.readerBackground.rawValue)"
    }

    static let chapterTransitionID = "reader.chapter-transition"
    static let previousChapterTransitionID = "reader.chapter-transition.previous"

    /// The last spread of the chapter is on screen.
    var isAtEnd: Bool {
        guard !pages.isEmpty, !isOnTransitionPage else { return false }
        if mode == .pagedRTL { return currentSpreadIndex == 0 }
        return currentSpreadIndex == spreads.count - 1
    }

    /// The first spread of the chapter is on screen.
    var isAtStart: Bool {
        guard !pages.isEmpty, !isOnTransitionPage else { return false }
        if mode == .pagedRTL { return currentSpread?.id == spreads.last?.id }
        return currentSpread?.id == spreads.first?.id
    }

    /// The transition page after the last page of a chapter with a next one, in the paged reader.
    var hasChapterTransitionPage: Bool {
        mode.isPaged && nextChapter != nil && !pages.isEmpty && store.settings.aidoku.alwaysShowsChapterTransition
    }

    /// The transition page before the first page of a chapter with a previous one.
    var hasPreviousChapterTransitionPage: Bool {
        mode.isPaged && previousChapter != nil && !pages.isEmpty && store.settings.aidoku.alwaysShowsChapterTransition
    }

    var isOnTransitionPage: Bool {
        currentPageID == Self.chapterTransitionID || currentPageID == Self.previousChapterTransitionID
    }

    var isOnPreviousTransitionPage: Bool {
        currentPageID == Self.previousChapterTransitionID
    }

    /// Everything the pager shows: a transition page from the previous chapter, the
    /// chapter's spreads, then the transition page to the next chapter. In right-to-left
    /// reading the array is the reverse way round, since the scroll runs the other way.
    var pagedSpreads: [ReaderSpread] {
        var list = spreads
        if hasChapterTransitionPage {
            let transition = ReaderSpread(id: Self.chapterTransitionID, pages: [])
            if mode == .pagedRTL {
                list.insert(transition, at: 0)
            } else {
                list.append(transition)
            }
        }
        if hasPreviousChapterTransitionPage {
            let transition = ReaderSpread(id: Self.previousChapterTransitionID, pages: [])
            if mode == .pagedRTL {
                list.append(transition)
            } else {
                list.insert(transition, at: 0)
            }
        }
        return list
    }

    var currentPagedSpread: ReaderSpread? {
        if isOnTransitionPage {
            return pagedSpreads.first { $0.id == currentPageID }
        }
        return currentSpread
    }

    var body: some View {
        ZStack {
            readerBackground.ignoresSafeArea()

            content
                .ignoresSafeArea()

            if store.settings.readerBrightness > 0 {
                Color.black
                    .opacity(min(max(store.settings.readerBrightness, 0), 1) * 0.85)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            if showsEInkFlash {
                Color.black
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            if showsTapZoneHint && !isLoading && activeTapZone != .disabled {
                TapZoneDiagram(zone: activeTapZone, framed: false, opacity: 0.45, borderColor: .white)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }

            if showsReadingModeHint && !isLoading {
                Text(mode.settingsTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .glassEffect(.regular, in: .capsule)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }

            if isLoading {
                if let previous = chapterTransitionFrom, mode.isPaged {
                    chapterTransition(from: previous, to: chapter)
                } else {
                    ProgressView()
                        .controlSize(.large)
                        .frame(width: 64, height: 64)
                        .glassEffect(.regular, in: .circle)
                }
            }

            if let errorMessage {
                VStack(spacing: 14) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)

                    Text("Could not load the chapter")
                        .font(.headline)
                        .multilineTextAlignment(.center)

                    Text(errorMessage)
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)

                    HStack(spacing: Space.snug) {
                        Button("Try again") {
                            Task { await retry() }
                        }
                        .buttonStyle(.glass)

                        Button("Close") { close() }
                            .buttonStyle(.glassProminent)
                    }
                }
                .padding(24)
                .frame(maxWidth: 340)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                .padding(Space.edge)
            }

            if showChrome && !isLoading {
                topShadow
                chrome
            }

            if incognito && !(showChrome && !isLoading) {
                VStack {
                    HStack {
                        Spacer(minLength: 0)
                        Label("Incognito", systemImage: "theatermasks.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .glassEffect(.regular, in: .capsule)
                            .padding(.top, Space.tight)
                            .padding(.trailing, Space.edge)
                            .accessibilityLabel("Incognito reading")
                    }
                    Spacer(minLength: 0)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        }
        .offset(x: edgeSwipeOffset)
        .statusBarHidden(store.settings.aidoku.isReaderFullscreen || !showChrome)
        .persistentSystemOverlays(store.settings.aidoku.isReaderFullscreen ? .hidden : .automatic)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: store.settings.readerBackground)
        .background(
            GeometryReader { geometry in
                Color.clear
                    .onAppear { viewSize = geometry.size }
                    .onChange(of: geometry.size) { _, size in
                        viewSize = size
                    }
            }
        )
        .background(
            EdgeSwipeBackGesture(
                isEnabled: edgeSwipeEnabled,
                onChanged: handleEdgeSwipeChanged,
                onEnded: handleEdgeSwipeEnded,
                onCancelled: cancelEdgeSwipe
            )
        )
        .presentationBackground(.clear)
        .task(id: chapter.id) {
            // The chapter being left is added to the reading statistics before the next one loads.
            recordReadingTime()
            let firstOpen = !hasShownReadingModeHint
            await load()
            if !Task.isCancelled, !isLoading, errorMessage == nil, firstOpen {
                // Both hints belong to opening the reader, not to every chapter change.
                hasShownReadingModeHint = true
                flashTapZoneHint()
                flashReadingModeHint()
            }
        }
        .task(id: autoBackgroundKey) {
            guard store.settings.readerBackground == .auto, !isOnTransitionPage else { return }
            let page: PageRef?
            let pageChapter: Chapter
            if mode.isWebtoonLike {
                if let section = webtoonSections.first(where: { section in
                    section.pages.contains { $0.id == currentPageID }
                }) {
                    page = section.pages.first(where: { $0.id == currentPageID }) ?? section.pages.first
                    pageChapter = section.chapter
                } else {
                    page = webtoonSections.first?.pages.first
                    pageChapter = chapter
                }
            } else {
                page = pages.first(where: { $0.id == currentPageID }) ?? pages.first
                pageChapter = chapter
            }
            guard let page else { return }
            let image = await ImageStore.shared.pageImage(for: page, manga: manga, chapter: pageChapter)
            guard !Task.isCancelled else { return }
            autoBackgroundIsLight = ImageStore.isLight(image)
        }
        .onAppear {
            // Reading should not let the screen go dark mid-page.
            UIApplication.shared.isIdleTimerDisabled = store.settings.keepScreenOn
            readingSince = Date()
            applyReaderOrientation(store.settings.aidoku.readerOrientation)
        }
        .onChange(of: store.settings.aidoku.readerOrientation) { _, option in
            applyReaderOrientation(option)
        }
        .onChange(of: currentPageID) { _, _ in
            handlePageChange()
        }
        .onChange(of: mode) { _, newMode in
            if !newMode.isWebtoonLike { stopAutoScroll() }
            normalizePosition()
            if newMode.isWebtoonLike { aspectsTask?.cancel() }
            if !newMode.isPaged {
                nextChapterPreload?.cancel()
                nextChapterPreload = nil
                preloadedNextChapterID = nil
                previousChapterPreload?.cancel()
                previousChapterPreload = nil
                preloadedPreviousChapterID = nil
            }
            resetWebtoonFeed()
            preloadUpcoming()
            ensureAspects()
            saveProgress()
            if newMode.isWebtoonLike {
                requestNextWebtoonIfNearEnd()
            } else {
                preloadNextChapterIfNearEnd()
                preloadPreviousChapterIfNearStart()
            }
        }
        .onChange(of: webtoonNextChapter) { _, isOn in
            if isOn {
                requestNextWebtoonIfNearEnd()
            } else {
                resetWebtoonFeed()
            }
        }
        .onChange(of: doublePage) { _, isOn in
            normalizePosition()
            preloadUpcoming()
            if isOn {
                ensureAspects()
            } else {
                aspectsTask?.cancel()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                recordReadingTime()
                saveProgress()
                store.flush()
            } else {
                readingSince = Date()
            }
        }
        .onDisappear {
            recordReadingTime()
            UIApplication.shared.isIdleTimerDisabled = false
            TachidokuAppDelegate.orientationLock = .all
            preload?.cancel()
            nextChapterPreload?.cancel()
            previousChapterPreload?.cancel()
            chapterRefreshTask?.cancel()
            aspectsTask?.cancel()
            autoScrollTask?.cancel()
            pendingWebtoonTapTask?.cancel()
            saveProgress()
            rememberMode()
            store.flush()
        }
        .sheet(isPresented: $showsChapters) {
            ReaderChaptersSheet(manga: manga, chapters: chapters, current: chapter) { next in
                showsChapters = false
                // Picking the chapter already open only closes the list.
                guard next.id != chapter.id else { return }
                open(next, finished: false)
            }
        }
        .sheet(isPresented: $showsSettings) {
            ReaderSettingsSheet(
                mode: modeSelection,
                tapZone: activeTapZoneBinding,
                cropBorders: cropBordersBinding,
                autoScroll: autoScrollBinding
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(32)
            .presentationBackground(theme.background)
        }
    }

    /// Live Text on the pages: press and hold to select text right on the page.
    var liveTextEnabled: Bool {
        store.settings.aidoku.liveText && store.settings.aidoku.dictionaryEnabled
    }

    // MARK: - Content

    @ViewBuilder
    var content: some View {
        switch mode {
        case .webtoon, .continuous:
            ScrollView(.vertical) {
                // Pages meet with no gap in webtoon mode, the way a strip reads; continuous
                // keeps the same scroll with a gap between the pages. Only the chapter divider
                // and the end card bring their own space.
                LazyVStack(spacing: mode == .continuous ? 15 : 0) {
                    ForEach(Array(webtoonSections.enumerated()), id: \.element.id) { position, section in
                        if position > 0 {
                            webtoonDivider(for: section.chapter)
                        }
                        ForEach(section.pages) { page in
                            WebtoonPageView(
                                manga: manga,
                                chapter: section.chapter,
                                page: page,
                                ink: ink,
                                liveTextEnabled: liveTextEnabled,
                                options: webtoonViewOptions,
                                isZoomed: zoomedWebtoonPageID == page.id
                            ) {
                                toggleChrome()
                            }
                            .id(page.id)
                            // Scrolling brings a page near: the ones after it start loading now.
                            .onAppear {
                                webtoonPageAppeared(page, in: section)
                            }
                        }
                    }

                    chapterEnd
                        .padding(.vertical, Space.section)
                }
                .padding(.horizontal, readerSidePaddingPoints)
                .scrollTargetLayout()
            }
            .scrollPosition(id: $currentPageID, anchor: .top)
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentOffset.y
            } action: { oldY, newY in
                handleWebtoonScroll(from: oldY, to: newY)
            }
            // The pages on screen say where the scroll is, even before it settles, so
            // what comes next is asked for while the finger is still moving.
            .onScrollTargetVisibilityChange(idType: String.self, threshold: 0.05) { ids in
                Task { @MainActor in
                    webtoonVisiblePagesChanged(ids)
                }
            }
            .simultaneousGesture(
                SpatialTapGesture()
                    .onEnded { value in
                        handleTap(value.location, in: viewSize)
                    }
            )

        case .vertical:
            ScrollViewReader { proxy in
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        ForEach(pagedSpreads) { spread in
                            pagedSpreadView(spread, reversed: false)
                            .containerRelativeFrame([.horizontal, .vertical])
                            .id(spread.id)
                            // The next spread coming into view keeps the pages after it loading.
                            .onAppear {
                                if let index = spreads.firstIndex(where: { $0.id == spread.id }) {
                                    preloadUpcoming(after: index)
                                }
                            }
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: spreadBinding)
                .scrollIndicators(.hidden)
                .scrollDisabled(isZoomed)
                // A fresh pager for each chapter: a scroll position kept from the last one
                // (the transition page) would otherwise carry over to the new chapter's end.
                .id(chapter.id)
                .simultaneousGesture(pastEndSwipe(horizontal: false))
                .onChange(of: viewSize) { _, _ in
                    // After a rotation, back to the page being read.
                    if let spread = currentPagedSpread {
                        proxy.scrollTo(spread.id, anchor: .center)
                    }
                }
            }
            .overlay(alignment: .bottom) {
                if isAtEnd && !isLoading && !hasChapterTransitionPage {
                    chapterEnd
                        .padding(.bottom, showChrome ? 124 : Space.section)
                        .transition(.opacity)
                }
            }

        case .pagedLTR, .pagedRTL, .automatic:
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) {
                        ForEach(pagedSpreads) { spread in
                            pagedSpreadView(spread, reversed: mode == .pagedRTL)
                            .containerRelativeFrame([.horizontal, .vertical])
                            .id(spread.id)
                            // The next spread coming into view keeps the pages after it loading.
                            .onAppear {
                                if let index = spreads.firstIndex(where: { $0.id == spread.id }) {
                                    preloadUpcoming(after: index)
                                }
                            }
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: spreadBinding)
                .scrollIndicators(.hidden)
                .scrollDisabled(isZoomed)
                // A fresh pager for each chapter: a scroll position kept from the last one
                // (the transition page) would otherwise carry over to the new chapter's end.
                .id(chapter.id)
                .simultaneousGesture(pastEndSwipe(horizontal: true))
                .onChange(of: viewSize) { _, _ in
                    // After a rotation, back to the page being read.
                    if let spread = currentPagedSpread {
                        proxy.scrollTo(spread.id, anchor: .center)
                    }
                }
            }
            .overlay(alignment: .bottom) {
                if isAtEnd && !isLoading && !hasChapterTransitionPage {
                    chapterEnd
                        .padding(.bottom, showChrome ? 124 : Space.section)
                        .transition(.opacity)
                }
            }
        }
    }

    /// One item of the paged reader: a spread of the chapter, or the transition page to the
    /// next or previous chapter that sits on either side of it.
    @ViewBuilder
    func pagedSpreadView(_ spread: ReaderSpread, reversed: Bool) -> some View {
        if spread.id == Self.chapterTransitionID {
            if let next = nextChapter {
                chapterTransition(from: chapter, to: next)
                    .contentShape(Rectangle())
                    .onTapGesture { toggleChrome() }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Chapter \(chapter.numberText) done. Current: Chapter \(next.numberText)")
                    .accessibilityAction(named: Text("Next chapter")) { advanceToNextChapter() }
            }
        } else if spread.id == Self.previousChapterTransitionID {
            if let previous = previousChapter {
                chapterTransition(from: previous, to: chapter)
                    .contentShape(Rectangle())
                    .onTapGesture { toggleChrome() }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Previous: Chapter \(previous.numberText). Current: Chapter \(chapter.numberText)")
                    .accessibilityAction(named: Text("Previous chapter")) { openPreviousChapter() }
            }
        } else {
            let pageStep = mode == .pagedRTL ? -1 : 1
            PagedSpreadView(
                manga: manga,
                chapter: chapter,
                pages: spread.pages,
                reversed: reversed,
                background: readerBackground,
                ink: ink,
                liveTextEnabled: liveTextEnabled,
                splitHalf: spread.splitHalf,
                options: pagedViewOptions,
                onTap: { point, size in handleTap(point, in: size) },
                onZoom: { zoomed in
                    if zoomed {
                        zoomedSpreadIDs.insert(spread.id)
                    } else {
                        zoomedSpreadIDs.remove(spread.id)
                    }
                },
                onAspect: { id, ratio in
                    // The widths ahead are already known: only a new page writes.
                    if aspect[id] == nil { aspect[id] = ratio }
                },
                pageLabel: pageLabel(for: spread),
                onToggleChrome: { toggleChrome() },
                onPreviousPage: { turnSpread(by: -pageStep) },
                onNextPage: { turnSpread(by: pageStep) }
            )
        }
    }

    /// The black chapter transition shown between two chapters in the paged reader: where
    /// the reader came from and where it is going.
    func chapterTransition(from previous: Chapter, to current: Chapter) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 2) {
                Text("Previous:")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                Text("Chapter \(previous.numberText)")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.55))
            }

            VStack(spacing: 2) {
                Text("Current:")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                Text("Chapter \(current.numberText)")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .transition(.opacity)
    }

    /// The way on from the last page: the next chapter, or word that this was the last one.
    /// Floating glass pills over the page, the prominent one the way on.
    @ViewBuilder
    var chapterEnd: some View {
        let next = nextChapter
        GlassEffectContainer(spacing: 10) {
            VStack(spacing: 10) {
                Text(statusText(next: next))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .glassEffect(.regular, in: .capsule)

                if let next {
                    Button {
                        open(next)
                    } label: {
                        Label("Read chapter \(next.numberText)", systemImage: "arrow.right")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                }

                if !chapters.isEmpty {
                    Button("All chapters") {
                        showsChapters = true
                    }
                    .font(.footnote.weight(.semibold))
                    .buttonStyle(.glass)
                    .controlSize(.large)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, Space.edge)
    }

    func statusText(next: Chapter?) -> String {
        if next != nil {
            return "Chapter \(chapter.numberText) is done"
        }
        return chapters.isEmpty ? "End of chapter" : "This was the last chapter"
    }

    // MARK: - Chrome

    /// A dark shadow fading down from the top edge of the page, behind the controls and the
    /// status bar, so both stay readable over a light page.
    private var topShadow: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.65), location: 0),
                .init(color: .black.opacity(0.28), location: 0.45),
                .init(color: .clear, location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: 150)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .transition(.opacity)
    }

    /// The reader's controls float in Liquid Glass over the page: a pill with the title
    /// between the close, chapter list and options buttons at the top, and the page slider
    /// in a capsule at the bottom.
    var chrome: some View {
        VStack(spacing: 0) {
            topBar
            if showsBrightness {
                brightnessControl
                    .padding(.top, Space.snug)
                    .transition(.opacity)
            }
            Spacer(minLength: 0)
            bottomBar
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .transition(.opacity)
    }

    var topBar: some View {
        HStack(spacing: 10) {
            glassIconButton("xmark", label: "Close the reader") {
                close()
            }

            glassIconButton("list.bullet", label: "Chapters") {
                showsChapters = true
            }

            Spacer(minLength: 8)

            Text(chapter.name.isEmpty ? "Chapter \(chapter.numberText)" : chapter.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ink)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.9)
                .frame(maxWidth: .infinity)

            Spacer(minLength: 8)

            HStack(spacing: 0) {
                Menu {
                    Picker("Reading mode", selection: modeSelection) {
                        ForEach(ReadingMode.allCases) { option in
                            Label(option.title, systemImage: option.symbol).tag(option)
                        }
                    }
                    Picker("Tap zones", selection: activeTapZoneBinding) {
                        ForEach(ReaderTapZone.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    Divider()
                    Toggle(isOn: incognitoBinding) {
                        Label("Incognito", systemImage: "theatermasks")
                    }
                    if mode.isPaged {
                        Toggle("Double page", isOn: $doublePage)
                    }
                    if mode.isWebtoonLike {
                        Toggle("Continue to next chapter", isOn: $webtoonNextChapter)
                        if store.settings.aidoku.autoScroll {
                            Toggle(isOn: Binding(
                                get: { autoScroll },
                                set: { newValue in
                                    guard newValue != autoScroll else { return }
                                    toggleAutoScroll()
                                }
                            )) {
                                Label(
                                    autoScroll ? "Pause auto-scroll" : "Auto-scroll",
                                    systemImage: autoScroll ? "pause.fill" : "play.fill"
                                )
                            }
                        }
                    }
                    Divider()
                    Button(
                        store.isBookmarked(chapter) ? "Unbookmark chapter" : "Bookmark chapter",
                        systemImage: store.isBookmarked(chapter) ? "bookmark.fill" : "bookmark"
                    ) {
                        store.toggleBookmark(chapter)
                    }
                    downloadAction
                    Divider()
                    Button("Use as default", systemImage: "pin") {
                        autoWebtoonOverride = false
                        rememberMode()
                    }
                } label: {
                    Image(systemName: "textformat.size")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .accessibilityLabel("Reading settings")

                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                        showsBrightness.toggle()
                    }
                } label: {
                    Image(systemName: showsBrightness ? "sun.max.fill" : "sun.min")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showsBrightness ? "Hide brightness" : "Brightness")
            }
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .frame(maxWidth: 640)
    }

    var brightnessControl: some View {
        HStack(spacing: Space.snug) {
            Image(systemName: "sun.min")
                .accessibilityHidden(true)
            Slider(value: brightnessBinding, in: 0...1, onEditingChanged: { editing in
                if !editing { store.save() }
            })
                .accessibilityLabel("Brightness")
                .accessibilityValue("\(Int((store.settings.readerBrightness * 100).rounded())) percent")
            Image(systemName: "sun.max.fill")
                .accessibilityHidden(true)
        }
        .font(.caption)
        .foregroundStyle(.primary)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .frame(maxWidth: 520)
        .glassEffect(.regular, in: .capsule)
    }

    func glassIconButton(_ systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3.weight(.medium))
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel(label)
    }

    /// Keeps the chapter on the device, or takes it off, from the reading screen itself.
    @ViewBuilder
    var downloadAction: some View {
        if store.downloads.state(of: chapter) == .downloaded {
            Button("Remove download", systemImage: "trash", role: .destructive) {
                store.downloads.remove(key: chapter.id)
            }
        } else if store.downloads.canDownload(chapter) {
            Button("Download chapter", systemImage: "arrow.down.circle") {
                store.downloads.enqueue(chapter, manga: manga)
            }
        }
    }

    var bottomBar: some View {
        HStack(spacing: 10) {
            bottomBarButton(
                systemImage: store.isBookmarked(chapter) ? "bookmark.fill" : "bookmark",
                label: store.isBookmarked(chapter) ? "Remove bookmark" : "Bookmark chapter"
            ) {
                store.toggleBookmark(chapter)
            }
            .sensoryFeedback(.selection, trigger: store.isBookmarked(chapter))

            HStack(spacing: 12) {
                if store.settings.showPageNumber {
                    Text("\(pages.isEmpty ? 0 : currentIndex + 1)")
                        .font(.body.monospacedDigit())
                        .foregroundStyle(.primary)
                        .accessibilityHidden(true)
                }
                Slider(value: pageBinding, in: 1...Double(max(pages.count, 2)), step: 1)
                    .accessibilityLabel("Page")
                    .accessibilityValue("Page \(pages.isEmpty ? 0 : currentIndex + 1) of \(pages.count)")
                if store.settings.showPageNumber {
                    Text("\(pages.isEmpty ? 0 : pages.count)")
                        .font(.body.monospacedDigit())
                        .foregroundStyle(.primary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .glassEffect(.regular, in: .capsule)

            bottomBarButton(systemImage: "gearshape", label: "Reader settings") {
                showsSettings = true
            }
        }
        .frame(maxWidth: 620)
    }

    func bottomBarButton(
        systemImage: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title2.weight(.medium))
                .frame(width: 56, height: 56)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel(label)
    }

    var pageBinding: Binding<Double> {
        Binding(
            get: { Double(min(max(currentIndex + 1, 1), max(pages.count, 1))) },
            set: { value in
                guard !pages.isEmpty else { return }
                let index = min(max(Int(value.rounded()) - 1, 0), pages.count - 1)
                guard pages.indices.contains(index) else { return }
                currentSplitHalf = 0
                currentPageID = pages[index].id
            }
        )
    }

    /// The reading mode picker: Automatic stays selected while the reader uses the direction it
    /// resolves to for the title's source language.
    var modeSelection: Binding<ReadingMode> {
        Binding(
            get: { automaticMode ? .automatic : mode },
            set: { newValue in
                automaticMode = newValue == .automatic
                autoWebtoonOverride = false
                let resolved = ReadingMode.resolved(
                    newValue,
                    language: store.source(id: manga.sourceID)?.language
                )
                if store.settings.autoWebtoonMode, manga.isWebtoonTagged, newValue == .automatic {
                    autoWebtoonOverride = true
                    if mode != .webtoon { mode = .webtoon }
                } else if resolved != mode {
                    mode = resolved
                }
            }
        )
    }

    /// Advances the webtoon a page at a time without touching the screen.
    func toggleAutoScroll() {
        autoScroll.toggle()
        autoScrollTask?.cancel()
        autoScrollTask = nil
        guard autoScroll else { return }
        autoScrollTask = Task { @MainActor in
            while !Task.isCancelled, autoScroll {
                try? await Task.sleep(for: .seconds(autoScrollInterval))
                guard !Task.isCancelled, autoScroll else { return }
                advanceAutoScroll()
            }
        }
    }

    var autoScrollInterval: Double {
        let speed = min(max(store.settings.aidoku.autoScrollSpeed, 1), 10)
        return max(0.5, 6.5 - Double(speed) * 0.5)
    }

    func advanceAutoScroll() {
        if !mode.isWebtoonLike {
            guard !pages.isEmpty else {
                autoScroll = false
                return
            }
            guard !isOnTransitionPage, !isAtEnd else {
                autoScroll = false
                return
            }
            turnSpread(by: mode == .pagedRTL ? -1 : 1)
            return
        }
        let list = webtoonSections.flatMap(\.pages)
        guard let first = list.first else {
            autoScroll = false
            return
        }
        guard let pageID = currentPageID,
              let index = list.firstIndex(where: { $0.id == pageID })
        else {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.2)) {
                currentPageID = first.id
            }
            return
        }
        guard index + 1 < list.count else {
            autoScroll = false
            return
        }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.2)) {
            currentPageID = list[index + 1].id
        }
    }

    func stopAutoScroll() {
        autoScroll = false
        autoScrollTask?.cancel()
        autoScrollTask = nil
    }

    /// The pager's position, kept by page and mapped onto the spread it is in.
    var spreadBinding: Binding<String?> {
        Binding(
            get: { currentPagedSpread?.id },
            set: { newValue in
                guard let newValue else { return }
                if newValue == Self.chapterTransitionID || newValue == Self.previousChapterTransitionID {
                    currentPageID = newValue
                    return
                }
                guard let spread = spreads.first(where: { $0.id == newValue }),
                      let first = spread.pages.first
                else { return }
                let half = spread.splitHalf ?? 0
                if currentSplitHalf != half {
                    currentSplitHalf = half
                }
                currentPageID = first.id
            }
        )
    }

    // MARK: - Edge swipe back

    /// The edge gesture is off while one of the reader's sheets is up, and once the swipe
    /// has begun taking the reader away.
    var edgeSwipeEnabled: Bool {
        !showsChapters && !showsSettings && !edgeSwipeDismissing
    }

    func handleEdgeSwipeChanged(translation: CGFloat, width: CGFloat) {
        guard !edgeSwipeDismissing, width > 0 else { return }
        let offset = min(max(translation, 0), width)
        guard edgeSwipeOffset != offset else { return }
        // Follows the finger exactly, with no animation lagging behind it.
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            edgeSwipeOffset = offset
        }
    }

    func handleEdgeSwipeEnded(translation: CGFloat, velocity: CGFloat, width: CGFloat) {
        guard !edgeSwipeDismissing, width > 0 else { return }
        let distance = min(max(translation, edgeSwipeOffset), width)
        if distance >= width * 0.3 || (velocity > 500 && distance > 24) {
            completeEdgeSwipe(width: width)
        } else {
            cancelEdgeSwipe()
        }
    }

    func cancelEdgeSwipe() {
        guard !edgeSwipeDismissing else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            edgeSwipeOffset = 0
        }
    }

    /// Slides the reader the rest of the way off to the right, uncovering the page it was
    /// opened from, then closes it.
    func completeEdgeSwipe(width: CGFloat) {
        guard !edgeSwipeDismissing else { return }
        edgeSwipeDismissing = true
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            edgeSwipeOffset = width
        }
        Task { @MainActor in
            if !reduceMotion {
                try? await Task.sleep(for: .milliseconds(200))
            }
            close()
        }
    }

    // MARK: - Actions

    func toggleChrome() {
        webtoonScrollHideDistance = 0
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            showChrome.toggle()
            if !showChrome { showsBrightness = false }
        }
    }

    /// Whether reading should leave history, progress, read marks and statistics untouched.
    var incognito: Bool { store.settings.incognito }

    var incognitoBinding: Binding<Bool> {
        Binding(
            get: { store.settings.incognito },
            set: { value in
                // Time read belongs to the setting it was read under.
                recordReadingTime()
                store.settings.incognito = value
                store.save()
                readingSince = Date()
            }
        )
    }

    var brightnessBinding: Binding<Double> {
        Binding(
            get: { min(max(store.settings.readerBrightness, 0), 1) },
            set: { value in
                store.settings.readerBrightness = min(max(value, 0), 1)
            }
        )
    }

    /// Marks a chapter read for the reader, unless incognito reading is on.
    func markRead(_ target: Chapter) {
        guard !incognito else { return }
        store.markRead(target, manga: manga)
        deleteDownloadAfterReadingIfNeeded(target)
    }

    var activeTapZone: ReaderTapZone {
        mode.isWebtoonLike ? store.settings.aidoku.webtoonTapZone : store.settings.aidoku.pagedTapZone
    }

    var activeTapZoneInvert: TapZoneInvertOption {
        mode.isWebtoonLike
            ? store.settings.aidoku.webtoonTapZoneInvert
            : store.settings.aidoku.pagedTapZoneInvert
    }

    var pagedViewOptions: ReaderPagedOptions {
        let aidoku = store.settings.aidoku
        return ReaderPagedOptions(
            scaleType: aidoku.readerScaleType,
            zoomStart: aidoku.zoomStartPosition,
            doubleTapAnimation: aidoku.doubleTapAnimationSpeed.animationDuration,
            cropBorders: aidoku.cropBorders,
            autoZoomWideImages: aidoku.zoomsIntoWideImages,
            panWideImages: aidoku.pansWideImages,
            splitWidePages: aidoku.splitsWidePagesPaged,
            rotateWidePages: aidoku.rotatesWidePagesPaged,
            doubleTapEnabled: !aidoku.disableDoubleTap,
            sidePadding: readerSidePaddingPoints
        )
    }

    var webtoonViewOptions: ReaderWebtoonOptions {
        let aidoku = store.settings.aidoku
        return ReaderWebtoonOptions(
            cropBorders: aidoku.cropsWebtoonBorders,
            splitWidePages: aidoku.splitsWidePagesWebtoon,
            rotateWidePages: aidoku.rotatesWidePagesWebtoon
        )
    }

    /// How much horizontal padding the pages take from the side padding setting.
    var readerSidePaddingPoints: CGFloat {
        let percent = CGFloat(store.settings.aidoku.webtoonSidePadding)
        guard percent > 0, viewSize.width > 0 else { return 0 }
        return viewSize.width * percent / 200
    }

    var cropBordersBinding: Binding<Bool> {
        Binding(
            get: {
                mode.isWebtoonLike
                    ? store.settings.aidoku.cropsWebtoonBorders
                    : store.settings.aidoku.cropBorders
            },
            set: { value in
                if mode.isWebtoonLike {
                    store.settings.aidoku.cropsWebtoonBorders = value
                } else {
                    store.settings.aidoku.cropBorders = value
                }
            }
        )
    }

    var autoScrollBinding: Binding<Bool> {
        Binding(
            get: { autoScroll },
            set: { value in
                guard value != autoScroll else { return }
                toggleAutoScroll()
            }
        )
    }

    /// Keeps the screen in the orientation the reader setting asks for.
    @MainActor
    func applyReaderOrientation(_ option: ReaderOrientationOption) {
        let mask: UIInterfaceOrientationMask
        switch option {
        case .device: mask = .all
        case .portrait: mask = .portrait
        case .landscape: mask = .landscape
        }
        TachidokuAppDelegate.orientationLock = mask
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        guard let scene else { return }
        scene.windows.first(where: \.isKeyWindow)?.rootViewController?
            .setNeedsUpdateOfSupportedInterfaceOrientations()
        if option != .device {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
        }
    }

    func handleWebtoonScroll(from oldY: CGFloat, to newY: CGFloat) {
        guard showChrome, !isLoading else { return }
        guard newY > oldY else {
            webtoonScrollHideDistance = 0
            return
        }
        // Scroll updates arrive in small steps, so the distance is gathered across them.
        webtoonScrollHideDistance += newY - oldY
        let threshold = CGFloat(store.settings.aidoku.hideMenuOnScrollSensitivity.hideDistance)
        guard webtoonScrollHideDistance >= threshold else { return }
        webtoonScrollHideDistance = 0
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            showChrome = false
            showsBrightness = false
        }
    }

    var activeTapZoneBinding: Binding<ReaderTapZone> {
        Binding(
            get: { activeTapZone },
            set: { value in
                if mode.isWebtoonLike {
                    store.settings.aidoku.webtoonTapZone = value
                } else {
                    store.settings.aidoku.pagedTapZone = value
                }
                store.save()
            }
        )
    }

    func flashTapZoneHint() {
        guard store.settings.aidoku.showsTapZonesOnStart, activeTapZone != .disabled else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            showsTapZoneHint = true
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            withAnimation(.easeOut(duration: 0.25)) {
                showsTapZoneHint = false
            }
        }
    }

    func flashReadingModeHint() {
        guard store.settings.aidoku.showsReadingModeOnStart else { return }
        hasShownReadingModeHint = true
        withAnimation(.easeInOut(duration: 0.2)) {
            showsReadingModeHint = true
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.easeOut(duration: 0.25)) {
                showsReadingModeHint = false
            }
        }
    }

    func flashForEInk() {
        eInkFlashGeneration += 1
        let generation = eInkFlashGeneration
        showsEInkFlash = true
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(90))
            guard generation == eInkFlashGeneration else { return }
            showsEInkFlash = false
        }
    }

    func handleTap(_ point: CGPoint, in size: CGSize) {
        if showsTapZoneHint {
            withAnimation(.easeOut(duration: 0.15)) {
                showsTapZoneHint = false
            }
        }
        let zone = activeTapZone
        let action = zone.action(at: point, in: size, inversion: activeTapZoneInvert)
        if mode.isWebtoonLike {
            if store.settings.aidoku.allowsWebtoonDoubleTapZoom {
                let now = Date()
                if now.timeIntervalSince(lastWebtoonTapDate) < 0.3 {
                    lastWebtoonTapDate = .distantPast
                    pendingWebtoonTapTask?.cancel()
                    pendingWebtoonTapTask = nil
                    toggleWebtoonZoom()
                    return
                }
                lastWebtoonTapDate = now
                pendingWebtoonTapTask?.cancel()
                pendingWebtoonTapTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(280))
                    guard !Task.isCancelled else { return }
                    performWebtoonTap(action)
                }
                return
            }
            performWebtoonTap(action)
            return
        }
        // In a paged chapter the left edge goes back and the right forward, or the other way
        // for right-to-left manga; the chosen layout decides which zones do that and which
        // open the menu.
        let leftDelta = mode == .pagedRTL ? 1 : -1
        switch action {
        case .previous:
            turnSpread(by: leftDelta)
        case .next:
            turnSpread(by: -leftDelta)
        case .menu:
            toggleChrome()
        }
    }

    private func performWebtoonTap(_ action: ReaderTapZone.TapAction) {
        switch action {
        case .menu: toggleChrome()
        case .previous: stepWebtoonPage(by: -1)
        case .next: stepWebtoonPage(by: 1)
        }
    }

    private func toggleWebtoonZoom() {
        guard let pageID = currentPageID ?? webtoonSections.first?.pages.first?.id else { return }
        if store.settings.aidoku.disablesWebtoonZoomOut {
            if zoomedWebtoonPageID == nil {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    zoomedWebtoonPageID = pageID
                }
            }
            return
        }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            zoomedWebtoonPageID = zoomedWebtoonPageID == pageID ? nil : pageID
        }
    }

    func stepWebtoonPage(by delta: Int) {
        let list = webtoonSections.flatMap(\.pages)
        let ids = list.isEmpty ? pages.map(\.id) : list.map(\.id)
        guard let current = currentPageID, let index = ids.firstIndex(of: current) else { return }
        let target = index + delta
        guard ids.indices.contains(target) else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            currentPageID = ids[target]
        }
    }

    /// A swipe carried past a chapter transition page opens that chapter; the previous
    /// chapter's transition page sits before its first page, the next one's after its last.
    func pastEndSwipe(horizontal: Bool) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                // A swipe from the left edge going right belongs to the edge swipe back.
                if horizontal, value.startLocation.x <= EdgeSwipeBackGesture.edgeWidth,
                   value.translation.width > 0 {
                    return
                }
                if !swipeTracking {
                    swipeTracking = true
                    swipeBeganOnTransition = currentPageID == Self.chapterTransitionID
                    swipeBeganOnPreviousTransition = isOnPreviousTransitionPage
                }
            }
            .onEnded { value in
                let beganOnNext = swipeBeganOnTransition
                let beganOnPrevious = swipeBeganOnPreviousTransition
                swipeTracking = false
                swipeBeganOnTransition = false
                swipeBeganOnPreviousTransition = false
                guard !isZoomed, !isLoading else { return }
                let dx = value.translation.width
                let dy = value.translation.height
                let alongHorizontal = abs(dx) > abs(dy)
                if horizontal {
                    guard alongHorizontal else { return }
                    // A swipe from the left edge going right belongs to the edge swipe back.
                    if value.startLocation.x <= EdgeSwipeBackGesture.edgeWidth, dx > 0 { return }
                    let left = dx < -44
                    let right = dx > 44
                    let forward = mode == .pagedRTL ? right : left
                    let backward = mode == .pagedRTL ? left : right
                    if beganOnNext, forward {
                        advanceToNextChapter()
                    } else if beganOnPrevious, backward {
                        openPreviousChapter()
                    } else if forward, isAtEnd, !hasChapterTransitionPage {
                        advanceToNextChapter()
                    } else if backward, isAtStart, !hasPreviousChapterTransitionPage {
                        openPreviousChapter()
                    }
                } else {
                    guard abs(dy) > abs(dx) else { return }
                    if beganOnNext, dy < -44 {
                        advanceToNextChapter()
                    } else if beganOnPrevious, dy > 44 {
                        openPreviousChapter()
                    } else if dy < -44, isAtEnd, !hasChapterTransitionPage {
                        advanceToNextChapter()
                    } else if dy > 44, isAtStart, !hasPreviousChapterTransitionPage {
                        openPreviousChapter()
                    }
                }
            }
    }

    /// Opens the chapter after this one, staying in the reader.
    func advanceToNextChapter() {
        guard let next = nextChapter else { return }
        open(next)
    }

    /// Opens the chapter before this one at its last page, staying in the reader.
    func openPreviousChapter() {
        guard let previous = previousChapter, !isLoading else { return }
        open(previous, finished: false, atEnd: true)
    }

    func turnSpread(by delta: Int) {
        let list = pagedSpreads
        guard !list.isEmpty else { return }
        let currentID = isOnTransitionPage ? currentPageID : currentSpread?.id
        guard let currentID, let current = list.firstIndex(where: { $0.id == currentID }) else { return }
        let target = current + delta
        let forwardDelta = mode == .pagedRTL ? -1 : 1
        guard list.indices.contains(target) else {
            if (delta > 0) == (forwardDelta > 0) {
                advanceToNextChapter()
            } else {
                openPreviousChapter()
            }
            return
        }
        let destination = list[target]
        let animation: Animation? = store.settings.aidoku.animatePageTransitions && !reduceMotion
            ? .easeInOut(duration: 0.22)
            : nil
        withAnimation(animation) {
            if destination.id == Self.chapterTransitionID || destination.id == Self.previousChapterTransitionID {
                currentSplitHalf = 0
                currentPageID = destination.id
            } else if let first = destination.pages.first {
                currentSplitHalf = destination.splitHalf ?? 0
                currentPageID = first.id
            }
        }
    }

    func normalizePosition() {
        if isOnTransitionPage { return }
        guard let first = currentSpread?.pages.first else { return }
        if currentPageID != nil {
            currentSplitHalf = currentSpread?.splitHalf ?? 0
            currentPageID = first.id
        }
    }

    func handlePageChange() {
        guard !pages.isEmpty else { return }
        if store.settings.aidoku.flashesOnPageChange, mode.isPaged, !isOnTransitionPage {
            flashForEInk()
        }
        advanceWebtoonChapterIfNeeded()
        guard !pages.isEmpty else { return }
        if !incognito {
            store.updateProgress(
                manga: manga,
                chapter: chapter,
                page: currentIndex,
                total: pages.count
            )
            store.recordHistory(manga: manga, chapter: chapter, page: currentIndex, total: pages.count)
        }
        preloadUpcoming()
        ensureAspects()
        requestNextWebtoonIfNearEnd()
        preloadNextChapterIfNearEnd()
        preloadPreviousChapterIfNearStart()
    }


}


