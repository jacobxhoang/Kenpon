//
//  EdgeSwipeBackGesture.swift
//  Tachidoku
//
//  The left-edge swipe that takes the reader back to the page it was opened from,
//  the way a swipe from the edge pops a pushed screen.
//

import SwiftUI
import UIKit

/// Watches the left edge of the window for a rightward pan, without taking touches
/// anywhere else on the screen. The gesture is installed on the window so it sees
/// touches that begin on the page, the chrome and a zoomed image alike.
struct EdgeSwipeBackGesture: UIViewRepresentable {
    /// How close to the left edge a touch has to start, in points.
    static let edgeWidth: CGFloat = 24

    var isEnabled = true
    /// Called while the finger moves, with the distance dragged and the window width.
    var onChanged: (CGFloat, CGFloat) -> Void
    /// Called when the finger lifts, with the distance dragged, the rightward speed and the window width.
    var onEnded: (CGFloat, CGFloat, CGFloat) -> Void
    /// Called when the system takes the gesture away before it ends.
    var onCancelled: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WindowTrackerView {
        let view = WindowTrackerView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.windowChanged = { [weak coordinator = context.coordinator] window in
            coordinator?.attach(to: window)
        }
        context.coordinator.update(
            isEnabled: isEnabled,
            onChanged: onChanged,
            onEnded: onEnded,
            onCancelled: onCancelled
        )
        return view
    }

    func updateUIView(_ view: WindowTrackerView, context: Context) {
        view.windowChanged = { [weak coordinator = context.coordinator] window in
            coordinator?.attach(to: window)
        }
        context.coordinator.update(
            isEnabled: isEnabled,
            onChanged: onChanged,
            onEnded: onEnded,
            onCancelled: onCancelled
        )
    }

    static func dismantleUIView(_ view: WindowTrackerView, coordinator: Coordinator) {
        coordinator.uninstall()
    }

    /// A view that only exists to tell when it has joined a window, or left one.
    final class WindowTrackerView: UIView {
        var windowChanged: ((UIWindow?) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            windowChanged?(window)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private weak var window: UIWindow?
        private var recognizer: UIScreenEdgePanGestureRecognizer?
        private var isEnabled = true
        private var isTracking = false
        private var onChanged: ((CGFloat, CGFloat) -> Void)?
        private var onEnded: ((CGFloat, CGFloat, CGFloat) -> Void)?
        private var onCancelled: (() -> Void)?

        func update(
            isEnabled: Bool,
            onChanged: @escaping (CGFloat, CGFloat) -> Void,
            onEnded: @escaping (CGFloat, CGFloat, CGFloat) -> Void,
            onCancelled: @escaping () -> Void
        ) {
            self.onChanged = onChanged
            self.onEnded = onEnded
            self.onCancelled = onCancelled
            guard self.isEnabled != isEnabled else { return }
            self.isEnabled = isEnabled
            recognizer?.isEnabled = isEnabled
            if !isEnabled, isTracking {
                isTracking = false
                onCancelled()
            }
        }

        func attach(to window: UIWindow?) {
            guard self.window !== window || recognizer == nil else {
                recognizer?.isEnabled = isEnabled
                return
            }
            uninstall()
            guard let window else { return }
            let recognizer = UIScreenEdgePanGestureRecognizer(
                target: self,
                action: #selector(handlePan(_:))
            )
            recognizer.edges = .left
            recognizer.maximumNumberOfTouches = 1
            recognizer.delegate = self
            recognizer.isEnabled = isEnabled
            window.addGestureRecognizer(recognizer)
            self.window = window
            self.recognizer = recognizer
        }

        func uninstall() {
            isTracking = false
            if let recognizer {
                recognizer.view?.removeGestureRecognizer(recognizer)
                recognizer.delegate = nil
            }
            recognizer = nil
            window = nil
        }

        @objc private func handlePan(_ gesture: UIScreenEdgePanGestureRecognizer) {
            guard let view = gesture.view else { return }
            let width = view.bounds.width
            switch gesture.state {
            case .began:
                isTracking = true
                onChanged?(0, width)
            case .changed:
                guard isTracking else { return }
                onChanged?(gesture.translation(in: view).x, width)
            case .ended:
                guard isTracking else { return }
                isTracking = false
                onEnded?(gesture.translation(in: view).x, gesture.velocity(in: view).x, width)
            case .cancelled, .failed:
                guard isTracking else { return }
                isTracking = false
                onCancelled?()
            default:
                break
            }
        }

        // MARK: - UIGestureRecognizerDelegate

        /// Only touches that start at the left edge are the gesture's concern; anywhere
        /// else it stays out of the way and lets scroll views and paging work untouched.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard gestureRecognizer === recognizer, isEnabled, let view = gestureRecognizer.view else {
                return false
            }
            guard touch.type == .direct else { return false }
            let location = touch.location(in: view)
            return location.x >= 0 && location.x <= EdgeSwipeBackGesture.edgeWidth
        }

        /// A left-edge swipe is only a rightward drag; vertical drags belong to the
        /// webtoon scroll and leftward drags to the pager turning its page.
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard gestureRecognizer === recognizer, isEnabled else { return false }
            guard let pan = gestureRecognizer as? UIScreenEdgePanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return velocity.x > 0 && velocity.x > abs(velocity.y)
        }

        /// The edge swipe wins over scroll views and the page panner when both start at
        /// the edge, so the page does not turn under the reader while it slides away.
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            gestureRecognizer === recognizer && otherGestureRecognizer is UIPanGestureRecognizer
        }
    }
}
