//
//  ReaderPageViews.swift
//  Yomu
//
//  The pages a chapter is drawn with: a paged spread with zoom and panning, and
//  one webtoon page. Both carry VoiceOver labels and actions so pages can be read
//  and turned without touch gestures.
//

import SwiftUI
import UIKit

/// The display options that shape a paged spread: how the image scales, where a
/// zoom starts, wide-page handling and the double tap zoom.
struct ReaderPagedOptions: Equatable {
    var scaleType: ScaleTypeOption = .fitScreen
    var zoomStart: ZoomStartPositionOption = .automatic
    var doubleTapAnimation: Double? = 0.5
    var cropBorders = false
    var autoZoomWideImages = true
    var panWideImages = true
    var splitWidePages = false
    var rotateWidePages = false
    var doubleTapEnabled = true
    var sidePadding: CGFloat = 0
}

/// The display options that shape a page in the long strip scroll.
struct ReaderWebtoonOptions: Equatable {
    var cropBorders = false
    var splitWidePages = false
    var rotateWidePages = false
}

/// One spread: a page, or two side by side, with pinch to zoom, panning while
/// zoomed and a double tap between fit and 2×.
struct PagedSpreadView: View {
    let manga: Manga
    let chapter: Chapter
    let pages: [PageRef]
    let reversed: Bool
    let background: Color
    /// What sits on the page: the spinner has to contrast with the background.
    let ink: Color
    let liveTextEnabled: Bool
    /// When a wide page was split in two, which half this spread shows.
    let splitHalf: Int?
    let options: ReaderPagedOptions
    let onTap: (CGPoint, CGSize) -> Void
    let onZoom: (Bool) -> Void
    let onAspect: (String, CGFloat) -> Void
    let pageLabel: String
    let onToggleChrome: () -> Void
    let onPreviousPage: () -> Void
    let onNextPage: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var images: [UIImage] = []
    @State private var zoom: CGFloat = 1
    @State private var baseZoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero
    @State private var containerSize: CGSize = .zero
    @State private var pendingTap: Task<Void, Never>?
    @State private var lastTapDate = Date.distantPast

    init(
        manga: Manga,
        chapter: Chapter,
        pages: [PageRef],
        reversed: Bool,
        background: Color,
        ink: Color,
        liveTextEnabled: Bool,
        splitHalf: Int? = nil,
        options: ReaderPagedOptions = ReaderPagedOptions(),
        onTap: @escaping (CGPoint, CGSize) -> Void,
        onZoom: @escaping (Bool) -> Void,
        onAspect: @escaping (String, CGFloat) -> Void,
        pageLabel: String,
        onToggleChrome: @escaping () -> Void,
        onPreviousPage: @escaping () -> Void,
        onNextPage: @escaping () -> Void
    ) {
        self.manga = manga
        self.chapter = chapter
        self.pages = pages
        self.reversed = reversed
        self.background = background
        self.ink = ink
        self.liveTextEnabled = liveTextEnabled
        self.splitHalf = splitHalf
        self.options = options
        self.onTap = onTap
        self.onZoom = onZoom
        self.onAspect = onAspect
        self.pageLabel = pageLabel
        self.onToggleChrome = onToggleChrome
        self.onPreviousPage = onPreviousPage
        self.onNextPage = onNextPage

        // A spread both pages of which are prefetched is drawn on the first frame, as long
        // as nothing has to be cut out of it first.
        if splitHalf == nil, !options.cropBorders {
            let cached = pages.map { ImageStore.shared.cachedPageImage(for: $0, manga: manga, chapter: chapter) }
            _images = State(initialValue: cached.allSatisfy { $0 != nil } ? cached.compactMap { $0 } : [])
        }
    }

    private var imageTaskKey: String {
        "\(pages.map(\.id).joined(separator: "|"))|\(splitHalf.map(String.init) ?? "-")|\(options.cropBorders ? 1 : 0)"
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                background

                if images.isEmpty {
                    ProgressView()
                        .tint(ink)
                        .transition(.opacity)
                } else {
                    pannable(size: geometry.size)
                        .transition(.opacity)
                    if canPan(in: geometry.size) {
                        PagePanGesture(
                            onChanged: { translation in
                                applyPan(translation, in: geometry.size)
                            },
                            onEnded: { translation, velocity in
                                endPan(translation, velocity: velocity, in: geometry.size)
                            },
                            onCancelled: { translation in
                                cancelPan(translation, in: geometry.size)
                            }
                        )
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .contentShape(Rectangle())
            .simultaneousGesture(
                SpatialTapGesture()
                    .onEnded { value in
                        handleTap(at: value.location, in: geometry.size)
                    }
            )
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        zoom = min(max(baseZoom * value.magnification, 1), 4)
                    }
                    .onEnded { _ in
                        baseZoom = zoom
                        if zoom <= 1.01 {
                            zoom = 1
                            offset = .zero
                            baseOffset = .zero
                        } else {
                            let clamped = clamp(offset, in: geometry.size, scale: zoom)
                            offset = clamped
                            baseOffset = clamped
                        }
                        onZoom(zoom > 1.01)
                    }
            )
            .onAppear {
                containerSize = geometry.size
                resetZoomForLayout(geometry.size)
            }
            .onChange(of: geometry.size) { _, newSize in
                containerSize = newSize
                resetZoomForLayout(newSize)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pageLabel)
        .accessibilityHint("Use the actions to turn the page or show reader controls")
        .accessibilityAction { onToggleChrome() }
        .accessibilityAction(named: Text("Next page")) { onNextPage() }
        .accessibilityAction(named: Text("Previous page")) { onPreviousPage() }
        .accessibilityAction(named: Text("Show reader controls")) { onToggleChrome() }
        .task(id: imageTaskKey) {
            await loadImages()
        }
    }

    @MainActor
    private func loadImages() async {
        zoom = 1
        baseZoom = 1
        offset = .zero
        baseOffset = .zero
        onZoom(false)

        // Both pages of a spread load at once, so the spread shows when the slower one is in.
        var loaded: [UIImage?] = pages.map {
            ImageStore.shared.cachedPageImage(for: $0, manga: manga, chapter: chapter)
        }
        if loaded.contains(where: { $0 == nil }) {
            await withTaskGroup(of: (Int, UIImage).self) { group in
                for (position, page) in pages.enumerated() where loaded[position] == nil {
                    group.addTask {
                        (position, await ImageStore.shared.pageImage(for: page, manga: manga, chapter: chapter))
                    }
                }
                for await (position, image) in group {
                    loaded[position] = image
                }
            }
        }
        guard !Task.isCancelled else { return }
        let fullImages = loaded.compactMap { $0 }
        guard !fullImages.isEmpty else { return }

        for (page, image) in zip(pages, fullImages) {
            let size = image.size
            onAspect(page.id, size.height > 0 ? size.width / size.height : 1)
        }

        let crop = options.cropBorders
        let half = pages.count == 1 ? splitHalf : nil
        let processed = fullImages.map { image -> UIImage in
            var result = image
            if crop { result = ReaderImageEdits.croppedBorders(result) }
            if let half { result = ReaderImageEdits.croppedHalf(result, half: half) }
            return result
        }
        if reduceMotion {
            images = processed
        } else {
            withAnimation(.easeOut(duration: 0.2)) { images = processed }
        }
        resetZoomForLayout(containerSize)
    }

    private func pannable(size: CGSize) -> some View {
        spread(in: size)
            .frame(width: size.width, height: size.height)
            .scaleEffect(zoom)
            .offset(offset)
            .contentShape(Rectangle())
    }

    private func canPan(in size: CGSize) -> Bool {
        guard zoom > 1.01 else { return false }
        if options.panWideImages { return true }
        let wide = images.contains { $0.size.width > $0.size.height * 1.05 }
        return !wide
    }

    @ViewBuilder
    private func spread(in size: CGSize) -> some View {
        let padding = min(max(options.sidePadding, 0), max(size.width / 2 - 1, 0))
        let content = CGSize(width: max(size.width - padding * 2, 1), height: size.height)
        if pages.count == 2, images.count == 2 {
            let half = CGSize(width: content.width / 2, height: content.height)
            HStack(spacing: 0) {
                if reversed {
                    pageImage(images[1], in: half)
                    pageImage(images[0], in: half)
                } else {
                    pageImage(images[0], in: half)
                    pageImage(images[1], in: half)
                }
            }
            .frame(width: size.width, height: size.height)
        } else if let image = images.first {
            pageImage(image, in: content, rotated: shouldRotate(image, in: content))
                .frame(width: size.width, height: size.height)
        }
    }

    private func shouldRotate(_ image: UIImage, in size: CGSize) -> Bool {
        options.rotateWidePages
            && splitHalf == nil
            && pages.count == 1
            && images.count == 1
            && image.size.width > image.size.height * 1.05
            && size.height > size.width
    }

    @ViewBuilder
    private func pageImage(_ image: UIImage, in size: CGSize, rotated: Bool = false) -> some View {
        if rotated {
            let scale = min(
                size.width / max(image.size.height, 1),
                size.height / max(image.size.width, 1)
            )
            let width = image.size.width * scale
            let height = image.size.height * scale
            LiveTextPageImage(image: image, liveTextEnabled: liveTextEnabled, contentMode: .scaleAspectFit)
                .frame(width: width, height: height)
                .rotationEffect(.degrees(90))
                .frame(width: size.width, height: size.height)
        } else {
            let target = displayedSize(for: image, in: size)
            LiveTextPageImage(
                image: image,
                liveTextEnabled: liveTextEnabled,
                contentMode: options.scaleType == .stretch ? .scaleToFill : .scaleAspectFit
            )
            .frame(width: target.width, height: target.height)
            .frame(width: size.width, height: size.height)
            .clipped()
        }
    }

    /// How large the page is drawn inside the viewport for the chosen scale type.
    private func displayedSize(for image: UIImage, in size: CGSize) -> CGSize {
        let imageWidth = max(image.size.width, 1)
        let imageHeight = max(image.size.height, 1)
        switch options.scaleType {
        case .stretch:
            return size
        case .fitScreen, .smartFit:
            let scale = min(size.width / imageWidth, size.height / imageHeight)
            return CGSize(width: imageWidth * scale, height: imageHeight * scale)
        case .fitWidth:
            let scale = size.width / imageWidth
            return CGSize(width: size.width, height: imageHeight * scale)
        case .fitHeight:
            let scale = size.height / imageHeight
            return CGSize(width: imageWidth * scale, height: size.height)
        case .originalSize:
            return CGSize(width: imageWidth, height: imageHeight)
        }
    }

    private func initialZoom(in size: CGSize) -> CGFloat {
        guard options.autoZoomWideImages, options.scaleType == .fitScreen,
              splitHalf == nil, pages.count == 1, let image = images.first
        else { return 1 }
        let ratio = image.size.width / max(image.size.height, 1)
        let containerRatio = size.width / max(size.height, 1)
        guard ratio > 1.05, ratio > containerRatio else { return 1 }
        if options.rotateWidePages, size.height > size.width { return 1 }
        let displayedHeight = size.width / ratio
        guard displayedHeight > 0 else { return 1 }
        return min(max(size.height / displayedHeight, 1), 4)
    }

    private func initialOffset(for zoom: CGFloat, in size: CGSize) -> CGSize {
        guard zoom > 1.01 else { return .zero }
        let maxX = (zoom - 1) * size.width / 2
        switch options.zoomStart {
        case .left: return CGSize(width: maxX, height: 0)
        case .right: return CGSize(width: -maxX, height: 0)
        case .center: return .zero
        case .automatic: return CGSize(width: reversed ? -maxX : maxX, height: 0)
        }
    }

    private func resetZoomForLayout(_ size: CGSize) {
        guard size.width > 0, size.height > 0, !images.isEmpty else {
            zoom = 1
            baseZoom = 1
            offset = .zero
            baseOffset = .zero
            onZoom(false)
            return
        }
        let initial = initialZoom(in: size)
        let initialOffset = initialOffset(for: initial, in: size)
        zoom = initial
        baseZoom = initial
        offset = initialOffset
        baseOffset = initialOffset
        onZoom(initial > 1.01)
    }

    private func applyPan(_ translation: CGSize, in size: CGSize) {
        let maxX = max((zoom - 1) * size.width / 2, 0)
        let maxY = max((zoom - 1) * size.height / 2, 0)
        let proposedX = baseOffset.width + translation.width
        let proposedY = baseOffset.height + translation.height
        // Pulling past the image's left or right edge shows a gap the next page comes
        // into; releasing far enough there turns the page.
        let width: CGFloat
        if proposedX > maxX {
            width = maxX + min(proposedX - maxX, size.width)
        } else if proposedX < -maxX {
            width = -maxX - min(-maxX - proposedX, size.width)
        } else {
            width = proposedX
        }
        let height = min(max(proposedY, -maxY), maxY)
        setPanOffset(CGSize(width: width, height: height), base: false)
    }

    private func endPan(_ translation: CGSize, velocity: CGPoint, in size: CGSize) {
        let maxX = max((zoom - 1) * size.width / 2, 0)
        let proposed = CGSize(
            width: baseOffset.width + translation.width,
            height: baseOffset.height + translation.height
        )
        let excess: CGFloat
        if proposed.width > maxX {
            excess = min(proposed.width - maxX, size.width)
        } else if proposed.width < -maxX {
            excess = -min(-maxX - proposed.width, size.width)
        } else {
            excess = 0
        }
        let clamped = clamp(proposed, in: size, scale: zoom)
        let threshold = max(56, min(size.width * 0.18, 120))
        let flicked = abs(excess) > 24 && (excess > 0 ? velocity.x > 500 : velocity.x < -500)
        guard abs(excess) >= threshold || flicked else {
            snapPanBack(to: clamped)
            return
        }

        setPanOffset(clamped, base: true)
        if excess > 0 {
            if reversed { onNextPage() } else { onPreviousPage() }
        } else {
            if reversed { onPreviousPage() } else { onNextPage() }
        }
    }

    private func cancelPan(_ translation: CGSize, in size: CGSize) {
        let proposed = CGSize(
            width: baseOffset.width + translation.width,
            height: baseOffset.height + translation.height
        )
        snapPanBack(to: clamp(proposed, in: size, scale: zoom))
    }

    private func setPanOffset(_ value: CGSize, base: Bool) {
        // Follow the finger without an in-flight animation pulling the page back.
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            offset = value
            if base { baseOffset = value }
        }
    }

    private func snapPanBack(to value: CGSize) {
        baseOffset = value
        if reduceMotion {
            offset = value
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                offset = value
            }
        }
    }

    private func clamp(_ offset: CGSize, in size: CGSize, scale: CGFloat) -> CGSize {
        let maxX = max((scale - 1) * size.width / 2, 0)
        let maxY = max((scale - 1) * size.height / 2, 0)
        return CGSize(
            width: min(max(offset.width, -maxX), maxX),
            height: min(max(offset.height, -maxY), maxY)
        )
    }

    private func handleTap(at location: CGPoint, in size: CGSize) {
        guard options.doubleTapEnabled else {
            onTap(location, size)
            return
        }
        let now = Date()
        if now.timeIntervalSince(lastTapDate) < 0.3 {
            lastTapDate = .distantPast
            pendingTap?.cancel()
            pendingTap = nil
            toggleZoom(at: location, in: size)
            return
        }

        lastTapDate = now
        pendingTap?.cancel()
        pendingTap = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(280))
            guard !Task.isCancelled else { return }
            onTap(location, size)
        }
    }

    private func toggleZoom(at location: CGPoint, in size: CGSize) {
        let duration = options.doubleTapAnimation
        let animate = !reduceMotion && duration != nil

        func apply(_ changes: () -> Void) {
            if animate, let duration {
                withAnimation(.easeInOut(duration: duration)) {
                    changes()
                }
            } else {
                changes()
            }
        }

        if zoom > 1.01 {
            apply {
                zoom = 1
                offset = .zero
            }
            baseZoom = 1
            baseOffset = .zero
            onZoom(false)
            return
        }

        let targetZoom: CGFloat = 2
        let maxX = (targetZoom - 1) * size.width / 2
        let targetOffset: CGSize
        switch options.zoomStart {
        case .left:
            targetOffset = CGSize(width: maxX, height: 0)
        case .right:
            targetOffset = CGSize(width: -maxX, height: 0)
        case .center:
            targetOffset = .zero
        case .automatic:
            let x = min(max(location.x / max(size.width, 1), 0), 1)
            if x < 0.4 {
                targetOffset = CGSize(width: maxX, height: 0)
            } else if x > 0.6 {
                targetOffset = CGSize(width: -maxX, height: 0)
            } else {
                targetOffset = .zero
            }
        }
        apply {
            zoom = targetZoom
            offset = targetOffset
        }
        baseZoom = targetZoom
        baseOffset = targetOffset
        onZoom(true)
    }
}

/// One-finger panning for a zoomed page. The recognizer sits on a fixed overlay rather
/// than on the page itself, so the page moving under the finger never disturbs the touch
/// or its translation: it tracks the finger point for point.
private struct PagePanGesture: UIViewRepresentable {
    let onChanged: (CGSize) -> Void
    let onEnded: (CGSize, CGPoint) -> Void
    let onCancelled: (CGSize) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.isMultipleTouchEnabled = true
        let recognizer = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePan(_:))
        )
        recognizer.maximumNumberOfTouches = 1
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delegate = context.coordinator
        view.addGestureRecognizer(recognizer)
        context.coordinator.update(onChanged: onChanged, onEnded: onEnded, onCancelled: onCancelled)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.update(onChanged: onChanged, onEnded: onEnded, onCancelled: onCancelled)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private var onChanged: ((CGSize) -> Void)?
        private var onEnded: ((CGSize, CGPoint) -> Void)?
        private var onCancelled: ((CGSize) -> Void)?

        func update(
            onChanged: @escaping (CGSize) -> Void,
            onEnded: @escaping (CGSize, CGPoint) -> Void,
            onCancelled: @escaping (CGSize) -> Void
        ) {
            self.onChanged = onChanged
            self.onEnded = onEnded
            self.onCancelled = onCancelled
        }

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let view = gesture.view else { return }
            let translation = gesture.translation(in: view)
            let delta = CGSize(width: translation.x, height: translation.y)
            switch gesture.state {
            case .changed:
                onChanged?(delta)
            case .ended:
                let velocity = gesture.velocity(in: view)
                onEnded?(delta, CGPoint(x: velocity.x, y: velocity.y))
            case .cancelled, .failed:
                onCancelled?(delta)
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
            return pan.numberOfTouches <= 1
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            otherGestureRecognizer is UIPinchGestureRecognizer || otherGestureRecognizer is UIRotationGestureRecognizer
        }

        /// A rightward drag from the left edge belongs to the reader's swipe back.
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            otherGestureRecognizer is UIScreenEdgePanGestureRecognizer
        }
    }
}

struct WebtoonPageView: View {
    let manga: Manga
    let chapter: Chapter
    let page: PageRef
    let ink: Color
    let liveTextEnabled: Bool
    let options: ReaderWebtoonOptions
    let isZoomed: Bool
    let onTap: () -> Void

    @State private var image: UIImage?
    /// The two halves of a wide page cut apart, worked out once when the page loads.
    @State private var splitHalves: [UIImage] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        manga: Manga,
        chapter: Chapter,
        page: PageRef,
        ink: Color,
        liveTextEnabled: Bool,
        options: ReaderWebtoonOptions = ReaderWebtoonOptions(),
        isZoomed: Bool = false,
        onTap: @escaping () -> Void
    ) {
        self.manga = manga
        self.chapter = chapter
        self.page = page
        self.ink = ink
        self.liveTextEnabled = liveTextEnabled
        self.options = options
        self.isZoomed = isZoomed
        self.onTap = onTap
        // A page prefetched is drawn on the first frame, with no placeholder before it,
        // unless it still has to be edited into the shape the settings ask for.
        if !options.cropBorders, !options.rotateWidePages, !options.splitWidePages {
            _image = State(initialValue: ImageStore.shared.cachedPageImage(for: page, manga: manga, chapter: chapter))
        }
    }

    private var imageTaskKey: String {
        "\(page.id)|\(options.cropBorders ? 1 : 0)|\(options.rotateWidePages ? 1 : 0)|\(options.splitWidePages ? 1 : 0)"
    }

    var body: some View {
        Group {
            if let image {
                if options.splitWidePages, image.size.width > image.size.height * 1.05,
                   splitHalves.count == 2 {
                    VStack(spacing: 0) {
                        halfImage(splitHalves[0])
                        halfImage(splitHalves[1])
                    }
                    .scaleEffect(isZoomed ? 2 : 1)
                    .clipped()
                    .transition(.opacity)
                } else {
                    pageImage(image)
                        .transition(.opacity)
                }
            } else {
                Rectangle()
                    .fill(ink.opacity(0.10))
                    .frame(height: 420)
                    .overlay {
                        ProgressView()
                            .tint(ink.opacity(0.6))
                    }
                    .transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(page.index + 1)")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Shows or hides reader controls")
        .accessibilityAction { onTap() }
        .task(id: imageTaskKey) {
            var loaded = ImageStore.shared.cachedPageImage(for: page, manga: manga, chapter: chapter)
            if loaded == nil {
                loaded = await ImageStore.shared.pageImage(for: page, manga: manga, chapter: chapter)
            }
            guard !Task.isCancelled else { return }
            if let raw = loaded {
                let crop = options.cropBorders
                let rotate = options.rotateWidePages && !options.splitWidePages
                let split = options.splitWidePages && raw.size.width > raw.size.height * 1.05
                if crop || rotate || split {
                    let prepared = await Task.detached(priority: .userInitiated) { () -> (UIImage, [UIImage]) in
                        var result = raw
                        let isWide = result.size.width > result.size.height * 1.05
                        if crop { result = ReaderImageEdits.croppedBorders(result) }
                        if rotate, isWide { result = ReaderImageEdits.rotatedClockwise(result) }
                        var halves: [UIImage] = []
                        if split, result.size.width > result.size.height * 1.05 {
                            halves = [
                                ReaderImageEdits.croppedHalf(result, half: 0),
                                ReaderImageEdits.croppedHalf(result, half: 1),
                            ]
                        }
                        return (result, halves)
                    }.value
                    guard !Task.isCancelled else { return }
                    if reduceMotion {
                        image = prepared.0
                        splitHalves = prepared.1
                    } else {
                        withAnimation(.easeOut(duration: 0.2)) {
                            image = prepared.0
                            splitHalves = prepared.1
                        }
                    }
                    return
                }
            }
            guard !Task.isCancelled else { return }
            if reduceMotion {
                image = loaded
                splitHalves = []
            } else {
                withAnimation(.easeOut(duration: 0.2)) {
                    image = loaded
                    splitHalves = []
                }
            }
        }
    }

    private func pageImage(_ image: UIImage) -> some View {
        LiveTextPageImage(image: image, liveTextEnabled: liveTextEnabled)
            .aspectRatio(image.size.width / max(image.size.height, 1), contentMode: .fit)
            .frame(maxWidth: .infinity)
            .scaleEffect(isZoomed ? 2 : 1)
            .clipped()
    }

    private func halfImage(_ image: UIImage) -> some View {
        LiveTextPageImage(image: image, liveTextEnabled: liveTextEnabled)
            .aspectRatio(image.size.width / max(image.size.height, 1), contentMode: .fit)
            .frame(maxWidth: .infinity)
    }
}
