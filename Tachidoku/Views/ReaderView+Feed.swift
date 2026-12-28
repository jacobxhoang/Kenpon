//
//  ReaderView+Feed.swift
//  Yomu
//
//  The reader's paging geometry, the webtoon feed that carries on into the next
//  chapter, page preloading, progress and chapter loading.
//

import SwiftUI

extension ReaderView {
    var orderedPages: [PageRef] {
        mode == .pagedRTL ? Array(pages.reversed()) : pages
    }

    /// The pages as they are shown: two side by side in double-page mode, with
    /// a wide page kept on its own, or split into its two halves when asked for.
    var spreads: [ReaderSpread] {
        let ordered = orderedPages
        let splitWide = mode.isPaged && store.settings.aidoku.splitsWidePagesPaged
        guard doublePage, mode.isPaged else {
            return ordered.flatMap { page -> [ReaderSpread] in
                if splitWide, isWide(page) {
                    return splitSpreads(for: page)
                }
                return [ReaderSpread(id: page.id, pages: [page])]
            }
        }

        var result: [ReaderSpread] = []
        var index = 0
        while index < ordered.count {
            let first = ordered[index]
            if splitWide, isWide(first) {
                result.append(contentsOf: splitSpreads(for: first))
                index += 1
                continue
            }
            guard index + 1 < ordered.count else {
                result.append(ReaderSpread(id: first.id, pages: [first]))
                break
            }
            let second = ordered[index + 1]
            if splitWide, isWide(second) {
                result.append(ReaderSpread(id: first.id, pages: [first]))
                index += 1
                continue
            }
            if isWide(first) || isWide(second) {
                result.append(ReaderSpread(id: first.id, pages: [first]))
                index += 1
            } else {
                result.append(ReaderSpread(id: first.id, pages: [first, second]))
                index += 2
            }
        }
        return result
    }

    func splitSpreads(for page: PageRef) -> [ReaderSpread] {
        [
            ReaderSpread(id: "\(page.id)|split0", pages: [page], splitHalf: 0),
            ReaderSpread(id: "\(page.id)|split1", pages: [page], splitHalf: 1),
        ]
    }

    func isWide(_ page: PageRef) -> Bool {
        guard let ratio = aspect[page.id] else { return false }
        return ratio > 1.05
    }

    /// What VoiceOver reads for a spread: its pages and where they sit in the chapter.
    func pageLabel(for spread: ReaderSpread) -> String {
        let numbers = spread.pages.map { String($0.index + 1) }.joined(separator: " and ")
        let noun = spread.pages.count == 1 ? "Page" : "Pages"
        let base = "\(noun) \(numbers) of \(pages.count)"
        guard let half = spread.splitHalf else { return base }
        return "\(base), \(half == 0 ? "left" : "right") half"
    }

    var currentSpreadIndex: Int {
        if currentPageID == ReaderView.chapterTransitionID {
            return max(spreads.count - 1, 0)
        }
        if currentPageID == ReaderView.previousChapterTransitionID {
            return -1
        }
        guard let currentPageID else { return 0 }
        let list = spreads
        let matches = list.indices.filter { list[$0].pages.contains { $0.id == currentPageID } }
        if let exact = matches.first(where: { (list[$0].splitHalf ?? 0) == currentSplitHalf }) {
            return exact
        }
        return matches.first ?? 0
    }

    var currentSpread: ReaderSpread? {
        if isOnTransitionPage { return nil }
        guard !spreads.isEmpty else { return nil }
        return spreads.indices.contains(currentSpreadIndex) ? spreads[currentSpreadIndex] : spreads.first
    }

    var currentIndex: Int {
        if currentPageID == ReaderView.chapterTransitionID {
            return max(pages.count - 1, 0)
        }
        if currentPageID == ReaderView.previousChapterTransitionID {
            return 0
        }
        guard let currentPageID,
              let index = pages.firstIndex(where: { $0.id == currentPageID })
        else { return 0 }
        return index
    }

    func setChapters(_ list: [Chapter]) {
        chapters = list
        orderedChapters = ChapterOrdering.sorted(list, newestFirst: false)
    }

    /// The chapter list in reading order with the reader's skip options applied. The chapters
    /// named in `keeping` are always kept, so a chapter never loses track of itself.
    func navigationChapters(keeping ids: Set<String>) -> [Chapter] {
        var list = orderedChapters.isEmpty ? chapters : orderedChapters
        guard !list.isEmpty else { return list }
        let aidoku = store.settings.aidoku

        if aidoku.skipsFilteredChapters {
            switch store.settings.chapterFilter {
            case .all:
                break
            case .unread:
                list = list.filter { !store.isRead($0) || ids.contains($0.id) }
            case .downloaded:
                list = list.filter {
                    store.downloads.state(of: $0) == .downloaded || ids.contains($0.id)
                }
            }
        }

        if aidoku.skipDuplicateChapters {
            var seen = Set<Int>()
            var filtered: [Chapter] = []
            for item in list {
                if item.number.isFinite, item.number >= 0, item.number < 9_000_000_000_000 {
                    let key = Int((item.number * 1000).rounded())
                    if seen.contains(key) {
                        if !ids.contains(item.id) { continue }
                        filtered.removeAll { existing in
                            guard existing.number.isFinite, existing.number >= 0,
                                  existing.number < 9_000_000_000_000 else { return false }
                            return Int((existing.number * 1000).rounded()) == key && !ids.contains(existing.id)
                        }
                    } else {
                        seen.insert(key)
                    }
                }
                filtered.append(item)
            }
            list = filtered
        }

        if aidoku.skipsReadChapters {
            let unread = list.filter { !store.isRead($0) || ids.contains($0.id) }
            if !unread.isEmpty { list = unread }
        }
        return list
    }

    /// The chapter after the one given, in reading order. A source that numbers every chapter
    /// the same (-1) has no order by number: those fall back to when they came out.
    func nextChapter(after current: Chapter) -> Chapter? {
        let ordered = navigationChapters(keeping: [chapter.id, current.id])
        guard let index = ordered.firstIndex(where: { $0.id == current.id }),
              ordered.indices.contains(index + 1)
        else { return nil }
        return ordered[index + 1]
    }

    /// The chapter after the one being read.
    var nextChapter: Chapter? { nextChapter(after: chapter) }

    /// The chapter before the one given, in reading order.
    func previousChapter(before current: Chapter) -> Chapter? {
        let ordered = navigationChapters(keeping: [chapter.id, current.id])
        guard let index = ordered.firstIndex(where: { $0.id == current.id }), index > 0 else { return nil }
        return ordered[index - 1]
    }

    /// The chapter before the one being read.
    var previousChapter: Chapter? { previousChapter(before: chapter) }

    // MARK: - Webtoon: on into the next chapter

    /// What the webtoon scroll shows: the chapter being read first, then any next chapter's
    /// pages added below it.
    var webtoonSections: [WebtoonSection] {
        if !webtoonFeed.isEmpty { return webtoonFeed }
        guard !pages.isEmpty else { return [] }
        return [WebtoonSection(chapter: chapter, pages: pages)]
    }

    /// Starts the webtoon scroll over for the chapter open now: its pages alone, with the
    /// next chapter to be added below when the switch allows it.
    func resetWebtoonFeed() {
        webtoonFeedGeneration += 1
        loadingNextChapterID = nil
        failedNextChapterID = nil
        if mode.isWebtoonLike, !pages.isEmpty {
            webtoonFeed = [WebtoonSection(chapter: chapter, pages: pages)]
        } else {
            webtoonFeed = []
        }
    }

    /// Names the chapter whose pages follow the last page of the one before.
    func webtoonDivider(for next: Chapter) -> some View {
        HStack(spacing: Space.snug) {
            Rectangle()
                .fill(ink.opacity(0.22))
                .frame(height: 1)

            VStack(spacing: 2) {
                Text("Chapter \(next.numberText)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ink)
                if !next.name.isEmpty, next.name != "Chapter \(next.numberText)" {
                    Text(next.name)
                        .font(.caption)
                        .foregroundStyle(ink.opacity(0.7))
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            .multilineTextAlignment(.center)

            Rectangle()
                .fill(ink.opacity(0.22))
                .frame(height: 1)
        }
        .padding(.horizontal, Space.edge)
        .padding(.vertical, Space.snug)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(next.name.isEmpty ? "Chapter \(next.numberText)" : "Chapter \(next.numberText), \(next.name)")
    }

    func webtoonPageAppeared(_ page: PageRef, in section: WebtoonSection) {
        if section.chapter.id == chapter.id {
            guard let index = pages.firstIndex(where: { $0.id == page.id }) else { return }
            preloadUpcoming(after: index)
            if index >= max(pages.count - 3, 0) {
                loadNextWebtoonSectionIfNeeded()
            }
            return
        }
        // The end of the last chapter in the feed comes into view: get the chapter after
        // it ready too, even before the scroll settles into the one being read.
        guard webtoonFeed.last?.chapter.id == section.chapter.id,
              let index = section.pages.firstIndex(where: { $0.id == page.id }),
              index >= max(section.pages.count - 3, 0)
        else { return }
        loadNextWebtoonSectionIfNeeded(after: section.chapter)
    }

    /// The pages on screen changed: preload ahead in the chapter being read, get the next
    /// chapter's pages ready near its end, and mark a chapter read once the scroll has
    /// passed its last page into the next one.
    func webtoonVisiblePagesChanged(_ ids: [String]) {
        guard mode.isWebtoonLike, !ids.isEmpty else { return }

        if let furthest = pages.lastIndex(where: { ids.contains($0.id) }) {
            preloadUpcoming(after: furthest)
            if furthest >= max(pages.count - 3, 0) {
                loadNextWebtoonSectionIfNeeded()
            }
        }
        if let lastSection = webtoonFeed.last,
           let visible = lastSection.pages.lastIndex(where: { ids.contains($0.id) }),
           visible >= max(lastSection.pages.count - 3, 0) {
            loadNextWebtoonSectionIfNeeded(after: lastSection.chapter)
        }

        guard webtoonNextChapter, !webtoonFeed.isEmpty, !pages.isEmpty, let last = pages.last,
              !ids.contains(last.id),
              let activeIndex = webtoonFeed.firstIndex(where: { $0.chapter.id == chapter.id })
        else { return }

        let later = webtoonFeed.indices.filter { index in
            index > activeIndex && webtoonFeed[index].pages.contains { ids.contains($0.id) }
        }
        guard let passed = later.max() else { return }

        if !store.isRead(chapter) {
            markRead(chapter)
        }
        for section in webtoonFeed[(activeIndex + 1)..<passed] where !store.isRead(section.chapter) {
            markRead(section.chapter)
        }
    }

    /// Adds the next chapter's pages below the one being read, once the scroll is close to
    /// its end, when the menu's switch is on and a next chapter exists.
    func loadNextWebtoonSectionIfNeeded(after target: Chapter? = nil) {
        guard mode.isWebtoonLike, webtoonNextChapter, !pages.isEmpty else { return }
        let from = target ?? chapter
        guard let next = nextChapter(after: from) else { return }
        guard !webtoonFeed.contains(where: { $0.chapter.id == next.id }) else { return }
        guard loadingNextChapterID != next.id, failedNextChapterID != next.id else { return }
        if let last = webtoonFeed.last, last.chapter.id != from.id { return }

        let generation = webtoonFeedGeneration
        let manga = self.manga
        loadingNextChapterID = next.id
        Task { @MainActor in
            let loaded: [PageRef]
            if let downloaded = store.downloads.pages(for: next) {
                loaded = downloaded
            } else if let cached = store.cachedPages(for: next) {
                loaded = cached
            } else if let source = store.source(id: manga.sourceID),
                      let list = try? await source.pages(for: next, in: manga), !list.isEmpty {
                store.storePages(list, for: next)
                loaded = list
            } else {
                loaded = []
            }

            if loadingNextChapterID == next.id { loadingNextChapterID = nil }
            guard generation == webtoonFeedGeneration,
                  mode.isWebtoonLike, webtoonNextChapter,
                  webtoonFeed.last?.chapter.id == from.id,
                  nextChapter(after: from)?.id == next.id,
                  !webtoonFeed.contains(where: { $0.chapter.id == next.id })
            else { return }
            guard !loaded.isEmpty else {
                failedNextChapterID = next.id
                return
            }

            if webtoonFeed.isEmpty {
                webtoonFeed = [WebtoonSection(chapter: chapter, pages: pages)]
            }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                webtoonFeed.append(WebtoonSection(chapter: next, pages: loaded))
            }
        }
    }

    func requestNextWebtoonIfNearEnd() {
        guard mode.isWebtoonLike, webtoonNextChapter, !pages.isEmpty else { return }
        if currentIndex >= max(pages.count - 3, 0) {
            loadNextWebtoonSectionIfNeeded()
        }
    }

    /// Near the end of a paged chapter, asks for the next chapter's pages and prefetches
    /// their first images, so swiping past the transition page opens it already loaded.
    func preloadNextChapterIfNearEnd() {
        guard mode.isPaged, !pages.isEmpty, !isLoading, !limitsAheadLoading else { return }
        // In right-to-left reading the spreads run from the last page at index 0 to the first.
        let remainingSpreads = mode == .pagedRTL
            ? currentSpreadIndex
            : max(spreads.count - 1 - currentSpreadIndex, 0)
        let remainingPages = max(pages.count - 1 - currentIndex, 0)
        let nearEnd = isOnTransitionPage && currentPageID == ReaderView.chapterTransitionID
            || remainingSpreads <= max(spreadsAhead + 1, 3)
            || remainingPages <= pagesAhead + 2
        guard nearEnd, let next = nextChapter else {
            if nextChapter == nil, nextChapterPreload != nil || preloadedNextChapterID != nil {
                nextChapterPreload?.cancel()
                nextChapterPreload = nil
                preloadedNextChapterID = nil
            }
            return
        }
        guard preloadedNextChapterID != next.id else { return }
        nextChapterPreload?.cancel()
        preloadedNextChapterID = next.id

        let manga = self.manga
        let ahead = max(pagesAhead, 1)
        nextChapterPreload = Task { @MainActor in
            let loaded: [PageRef]
            if let downloaded = store.downloads.pages(for: next) {
                loaded = downloaded
            } else if let cached = store.cachedPages(for: next) {
                loaded = cached
            } else if let source = store.source(id: manga.sourceID),
                      let list = try? await source.pages(for: next, in: manga), !list.isEmpty {
                store.storePages(list, for: next)
                loaded = list
            } else {
                loaded = []
            }
            guard !Task.isCancelled else { return }
            guard !loaded.isEmpty else {
                // The ask failed or the source gave nothing: let the next page turn try again.
                if preloadedNextChapterID == next.id { preloadedNextChapterID = nil }
                return
            }
            await ImageStore.shared.prefetch(
                pages: Array(loaded.prefix(ahead)),
                manga: manga,
                chapter: next
            )
        }
    }

    /// Near the start of a paged chapter, asks for the previous chapter's pages and
    /// prefetches their last images, so swiping back to its last page opens it loaded.
    func preloadPreviousChapterIfNearStart() {
        guard mode.isPaged, !pages.isEmpty, !isLoading, !limitsAheadLoading else { return }
        let nearStart = isOnPreviousTransitionPage || isAtStart
        guard nearStart, let previous = previousChapter else {
            if previousChapter == nil, previousChapterPreload != nil || preloadedPreviousChapterID != nil {
                previousChapterPreload?.cancel()
                previousChapterPreload = nil
                preloadedPreviousChapterID = nil
            }
            return
        }
        guard preloadedPreviousChapterID != previous.id else { return }
        previousChapterPreload?.cancel()
        preloadedPreviousChapterID = previous.id

        let manga = self.manga
        let ahead = max(pagesAhead, 1)
        previousChapterPreload = Task { @MainActor in
            let loaded: [PageRef]
            if let downloaded = store.downloads.pages(for: previous) {
                loaded = downloaded
            } else if let cached = store.cachedPages(for: previous) {
                loaded = cached
            } else if let source = store.source(id: manga.sourceID),
                      let list = try? await source.pages(for: previous, in: manga), !list.isEmpty {
                store.storePages(list, for: previous)
                loaded = list
            } else {
                loaded = []
            }
            guard !Task.isCancelled else { return }
            guard !loaded.isEmpty else {
                if preloadedPreviousChapterID == previous.id { preloadedPreviousChapterID = nil }
                return
            }
            await ImageStore.shared.prefetch(
                pages: Array(loaded.suffix(ahead)),
                manga: manga,
                chapter: previous
            )
        }
    }

    /// When the scroll has moved into the next chapter's pages, that chapter becomes the one
    /// being read and the chapter left behind is marked read. The feed itself is left as it
    /// is, so the pages on screen do not move.
    func advanceWebtoonChapterIfNeeded() {
        guard mode.isWebtoonLike, !webtoonFeed.isEmpty, let id = currentPageID else { return }
        guard let index = webtoonFeed.firstIndex(where: { section in
            section.pages.contains { $0.id == id }
        }) else { return }
        let section = webtoonFeed[index]
        guard section.chapter.id != chapter.id else { return }

        for earlier in webtoonFeed[..<index] where !store.isRead(earlier.chapter) {
            markRead(earlier.chapter)
        }
        if index > 0, !store.isRead(chapter) {
            markRead(chapter)
        }
        chapter = section.chapter
        pages = section.pages
    }

    /// On a metered connection with "Load ahead only on Wi-Fi" on, only the next page is kept
    /// ready instead of the full look-ahead window.
    var limitsAheadLoading: Bool {
        store.settings.aidoku.loadsAheadOnlyOnWifi && !NetworkStatus.shared.isOnWiFi
    }

    /// Pages kept in hand ahead of the one on screen in webtoon mode: enough to keep
    /// scrolling at a steady pace while the next ones come in. Paged mode counts
    /// spreads instead (three, or six pages in double page).
    var pagesAhead: Int {
        if limitsAheadLoading { return 1 }
        return min(max(store.settings.aidoku.pagesToPreload, 1), 10)
    }
    var spreadsAhead: Int {
        if limitsAheadLoading { return 1 }
        return max(1, pagesAhead / 2)
    }

    /// Loads the pages the reader will show next — the pages or spreads after the one
    /// on screen — so scrolling or turning to them finds them already in hand. The
    /// pages asked for before are dropped from the queue; any still downloading carry on.
    func preloadUpcoming(after spreadIndex: Int? = nil) {
        let upcoming: [PageRef]
        if mode.isWebtoonLike {
            // A webtoon shows one page per spread: the page index is the spread index, and the
            // spreads list does not need building for every scroll step.
            let start = (spreadIndex ?? currentIndex) + 1
            guard start < pages.count else { return }
            let end = min(start + pagesAhead, pages.count)
            upcoming = Array(pages[start..<end])
        } else {
            let ordered = spreads
            let base = spreadIndex ?? currentSpreadIndex
            if mode == .pagedRTL {
                let end = max(base - spreadsAhead, 0)
                guard end < base else { return }
                upcoming = ordered[end..<base].flatMap(\.pages)
            } else {
                let start = base + 1
                guard start < ordered.count else { return }
                let end = min(start + spreadsAhead, ordered.count)
                upcoming = ordered[start..<end].flatMap(\.pages)
            }
        }

        // Values, not self: the loop and the task below must not carry the whole view into a
        // closure (the Swift 6 optimizer's closure lifetime pass crashes on it).
        let manga = self.manga
        let chapter = self.chapter
        let images = ImageStore.shared
        var pending: [PageRef] = []
        for page in upcoming {
            if images.cachedPageImage(for: page, manga: manga, chapter: chapter) == nil {
                pending.append(page)
            }
        }
        guard !pending.isEmpty else { return }

        preload?.cancel()
        preload = Task(priority: .utility) {
            await images.prefetch(pages: pending, manga: manga, chapter: chapter)
        }
    }

    /// Adds the time the chapter has been on screen for to the reading statistics, as the reader
    /// leaves or the app goes behind another one. Time spent in another app does not count.
    func recordReadingTime() {
        let now = Date()
        if !incognito {
            store.readingTime.record(now.timeIntervalSince(readingSince))
        }
        readingSince = now
    }

    func saveProgress() {
        guard !incognito, !pages.isEmpty else { return }
        store.updateProgress(
            manga: manga,
            chapter: chapter,
            page: currentIndex,
            total: pages.count
        )
    }

    func rememberMode() {
        if !autoWebtoonOverride {
            store.settings.readingMode = automaticMode ? .automatic : mode
        }
        store.settings.doublePage = doublePage
        store.settings.webtoonNextChapter = webtoonNextChapter
        store.save()
    }

    func close() {
        stopAutoScroll()
        if !incognito, !pages.isEmpty, !isOnTransitionPage, currentIndex >= pages.count - 1 {
            deleteDownloadAfterReadingIfNeeded(chapter)
        }
        saveProgress()
        rememberMode()
        store.flush()
        dismiss()
    }

    /// Moves on to another chapter without leaving the reader. A chapter that was read to its
    /// last page is marked read; one left early, or stepped away from through the chapter list,
    /// keeps whatever marks it had.
    func open(_ next: Chapter, finished: Bool = true, atEnd: Bool = false) {
        stopAutoScroll()
        // A preload for the chapter being opened carries on: its first pages land in the
        // cache while the chapter's page list loads.
        if preloadedNextChapterID != next.id {
            nextChapterPreload?.cancel()
            nextChapterPreload = nil
            preloadedNextChapterID = nil
        }
        if preloadedPreviousChapterID != next.id {
            previousChapterPreload?.cancel()
            previousChapterPreload = nil
            preloadedPreviousChapterID = nil
        }
        pendingOpenAtEnd = atEnd
        if finished {
            markRead(chapter)
            store.flush()
            chapterTransitionFrom = chapter
        } else {
            chapterTransitionFrom = nil
        }

        pages = []
        currentPageID = nil
        currentSplitHalf = 0
        zoomedWebtoonPageID = nil
        pendingWebtoonTapTask?.cancel()
        aspect = [:]
        loadGeneration += 1
        aspectsTask?.cancel()
        aspectsTask = nil
        chapterRefreshTask?.cancel()
        chapterRefreshTask = nil
        errorMessage = nil
        showChrome = true
        isLoading = true
        // A page left zoomed must not leave the next chapter's paging disabled.
        zoomedSpreadIDs.removeAll()
        resetWebtoonFeed()
        chapter = next
    }

    // MARK: - Loading

    /// Asks the source for the chapter's pages again, after a failure said what went wrong.
    func retry() async {
        errorMessage = nil
        isLoading = true
        await load()
    }

    func load() async {
        guard pages.isEmpty else { return }
        loadGeneration += 1
        let generation = loadGeneration
        zoomedWebtoonPageID = nil
        currentSplitHalf = 0

        // The mode is the reader's own from the chapter on: a change made while reading should
        // not be undone by turning to the next chapter.
        if !didLoadOnce {
            let stored = store.settings.readingMode
            automaticMode = stored == .automatic
            autoWebtoonOverride = false
            if store.settings.autoWebtoonMode, manga.isWebtoonTagged {
                mode = .webtoon
                automaticMode = false
                autoWebtoonOverride = true
            } else {
                mode = ReadingMode.resolved(stored, language: store.source(id: manga.sourceID)?.language)
            }
            doublePage = store.settings.doublePage || store.settings.aidoku.pagedPageLayout == .double
            webtoonNextChapter = store.settings.webtoonNextChapter && store.settings.aidoku.verticalInfiniteScroll
            didLoadOnce = true
        }

        // A downloaded chapter is read from the container, with no network.
        if let downloaded = store.downloads.pages(for: chapter) {
            pages = downloaded
            AppLog.debug(.reader, "Opened \(manga.title) — \(chapter.name) from downloads (\(downloaded.count) pages)")
        } else if let cached = store.cachedPages(for: chapter) {
            pages = cached
            AppLog.debug(.reader, "Opened \(manga.title) — \(chapter.name) from the chapter cache (\(cached.count) pages)")
        } else if let source = store.source(id: manga.sourceID) {
            let started = Date()
            do {
                let list = try await source.pages(for: chapter, in: manga)
                // Another chapter was opened while this one's pages were on their way.
                guard generation == loadGeneration, pages.isEmpty else { return }
                pages = list
                store.storePages(list, for: chapter)
                AppLog.info(.reader, "Loaded \(list.count) pages for \(manga.title) — \(chapter.name) in \(AppLog.elapsed(since: started))")
            } catch {
                guard generation == loadGeneration else { return }
                let message = UserFacingError.message(
                    for: error,
                    fallback: "Couldn't load this chapter. Check your connection and try again."
                )
                errorMessage = message
                AppLog.error(.reader, "Could not load pages for \(manga.title) — \(chapter.name): \(error.localizedDescription) (\(message))")
            }
        } else {
            errorMessage = DownloadError.noSource.localizedDescription
            AppLog.warning(.reader, "No source is available for \(manga.title) (\(manga.sourceID))")
        }

        guard generation == loadGeneration else { return }

        // A source that answers with nothing leaves the reader on a blank page: say so, with a
        // way to ask again, rather than showing nothing at all.
        if pages.isEmpty, errorMessage == nil {
            errorMessage = "This chapter has no pages to show."
            AppLog.warning(.reader, "\(manga.title) — \(chapter.name) returned no pages")
        }

        if pendingOpenAtEnd, let last = pages.last {
            currentPageID = last.id
        } else if let saved = store.readingProgress(for: manga),
           saved.chapterURL == chapter.url,
           pages.indices.contains(saved.pageIndex) {
            currentPageID = pages[saved.pageIndex].id
        } else {
            currentPageID = pages.first?.id
        }
        pendingOpenAtEnd = false

        resetWebtoonFeed()
        isLoading = false
        chapterTransitionFrom = nil
        preloadUpcoming()
        ensureAspects()

        if !pages.isEmpty, !incognito {
            store.recordHistory(manga: manga, chapter: chapter, page: currentIndex, total: pages.count)
        }

        // The chapter list is only needed at the last page, so it loads alongside the pages
        // instead of holding them up.
        await loadChapters()
        autoDownloadAheadIfNeeded()
        requestNextWebtoonIfNearEnd()
        preloadNextChapterIfNearEnd()
        preloadPreviousChapterIfNearStart()
    }

    /// Downloads the next unread chapters ahead while reading a downloaded chapter, when the
    /// chapter after it is downloaded too, as Mihon's download ahead option does.
    func autoDownloadAheadIfNeeded() {
        let count = store.settings.aidoku.autoDownloadWhileReading
        guard count > 0, !incognito else { return }
        guard store.downloads.state(of: chapter) == .downloaded else { return }
        guard !store.isCategoryExcludedFromDownloads(manga.id) else { return }
        let ordered = orderedChapters.isEmpty ? chapters : orderedChapters
        guard let index = ordered.firstIndex(where: { $0.id == chapter.id }),
              ordered.indices.contains(index + 1)
        else { return }
        let next = ordered[index + 1]
        guard store.downloads.state(of: next) == .downloaded else { return }

        var targets: [Chapter] = []
        var cursor = index + 2
        while cursor < ordered.count, targets.count < count {
            let candidate = ordered[cursor]
            cursor += 1
            if store.isRead(candidate) { continue }
            if store.downloads.canDownload(candidate) { targets.append(candidate) }
        }
        guard !targets.isEmpty else { return }
        store.downloads.enqueue(chapters: targets, manga: manga)
    }

    /// Deletes a downloaded chapter once it has been read, according to the reader's automatic
    /// delete option: the finished chapter, or one of the read chapters before it.
    func deleteDownloadAfterReadingIfNeeded(_ finished: Chapter) {
        guard !incognito else { return }
        guard let slots = store.settings.aidoku.deleteAfterReadingOption.slots else { return }
        let ordered = orderedChapters.isEmpty ? chapters : orderedChapters
        guard let index = ordered.firstIndex(where: { $0.id == finished.id }) else {
            if slots == 0,
               store.settings.aidoku.allowsDeletingBookmarkedChapters || !store.isBookmarked(finished) {
                store.downloads.remove(key: finished.id)
            }
            return
        }
        let targetIndex = index - slots
        guard ordered.indices.contains(targetIndex) else { return }
        let target = ordered[targetIndex]
        guard store.downloads.state(of: target) == .downloaded else { return }
        guard store.settings.aidoku.allowsDeletingBookmarkedChapters || !store.isBookmarked(target) else { return }
        store.downloads.remove(key: target.id)
    }

    /// The title's chapters, so the last page can offer the way on.
    func loadChapters() async {
        guard chapters.isEmpty else { return }

        // What was kept from before shows the way on at once; the source is asked after.
        var cachedAt: Date?
        if let cached = await store.chaptersCache.entry(for: manga.id), !cached.chapters.isEmpty {
            setChapters(cached.chapters)
            cachedAt = cached.updated
        }

        // Offline, the downloaded chapters are the ones that can be opened anyway.
        if chapters.isEmpty {
            let downloaded = store.downloads.entries(for: manga.id)
            if !downloaded.isEmpty {
                setChapters(downloaded.map { entry in
                    Chapter(
                        mangaID: manga.id,
                        url: entry.chapterURL,
                        name: entry.chapterName,
                        number: entry.chapterNumber,
                        dateUpload: entry.dateUpload
                    )
                })
            }
        }

        guard let source = store.source(id: manga.sourceID) else {
            if !chapters.isEmpty { store.recordChapterList(chapters, for: manga) }
            preloadNextChapterIfNearEnd()
            preloadPreviousChapterIfNearStart()
            return
        }

        // A list the title page read a moment ago is already current: opening a chapter does not
        // ask the extension for the same list again while its pages are loading.
        if !chapters.isEmpty {
            store.recordChapterList(chapters, for: manga)
            requestNextWebtoonIfNearEnd()
            preloadNextChapterIfNearEnd()
            preloadPreviousChapterIfNearStart()
            let fresh = cachedAt.map { Date().timeIntervalSince($0) < 300 } ?? false
            if !fresh {
                chapterRefreshTask?.cancel()
                chapterRefreshTask = Task {
                    if let list = try? await source.chapters(for: manga), !list.isEmpty {
                        setChapters(list)
                        store.chaptersCache.update(mangaID: manga.id, chapters: list)
                        store.recordChapterList(list, for: manga)
                        requestNextWebtoonIfNearEnd()
                        preloadNextChapterIfNearEnd()
                        preloadPreviousChapterIfNearStart()
                    }
                }
            }
            return
        }

        if let list = try? await source.chapters(for: manga), !list.isEmpty {
            setChapters(list)
            store.chaptersCache.update(mangaID: manga.id, chapters: list)
        }
        if !chapters.isEmpty { store.recordChapterList(chapters, for: manga) }
        requestNextWebtoonIfNearEnd()
        preloadNextChapterIfNearEnd()
        preloadPreviousChapterIfNearStart()
    }

    /// How many pages ahead of the reader their widths are worked out: enough for the spreads
    /// about to come on screen, not the whole chapter, so opening a chapter does not start
    /// downloading every one of its pages at once.
    static let aspectsAhead = 8
    static let aspectChunk = ExtensionRuntime.workerCount

    /// Works out how wide each upcoming page is, so a wide page can stand on its own. Only the
    /// window ahead of the current page is asked for; the pages behind already carry their width.
    func ensureAspects() {
        guard doublePage, mode.isPaged, !pages.isEmpty else { return }
        let start = currentIndex
        guard start < pages.count else { return }
        let window = pages[start..<min(start + Self.aspectsAhead, pages.count)]
        let known = aspect
        var pending: [PageRef] = []
        for page in window where known[page.id] == nil {
            pending.append(page)
        }
        guard !pending.isEmpty else { return }

        aspectsTask?.cancel()
        let manga = self.manga
        let chapter = self.chapter
        aspectsTask = Task(priority: .utility) {
            var index = 0
            while index < pending.count {
                if Task.isCancelled { return }
                let end = min(index + Self.aspectChunk, pending.count)
                let chunk = Array(pending[index..<end])
                index = end

                let ratios = await withTaskGroup(of: (String, CGFloat).self) { group -> [(String, CGFloat)] in
                    for page in chunk {
                        group.addTask {
                            let image = await ImageStore.shared.pageImage(for: page, manga: manga, chapter: chapter)
                            let size = image.size
                            return (page.id, size.height > 0 ? size.width / size.height : 1)
                        }
                    }
                    var ratios: [(String, CGFloat)] = []
                    for await ratio in group { ratios.append(ratio) }
                    return ratios
                }
                guard !Task.isCancelled else { return }
                // One change to `aspect` per group: each lays every spread out again.
                for (id, ratio) in ratios where aspect[id] == nil {
                    aspect[id] = ratio
                }
            }
        }
    }
}
