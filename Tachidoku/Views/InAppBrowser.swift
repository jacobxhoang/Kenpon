//
//  InAppBrowser.swift
//  Tachidoku
//
//  Opens web links in the system's in-app browser over the current screen.
//

import SafariServices
import UIKit

@MainActor
enum InAppBrowser {
    /// Shows the URL in SFSafariViewController, the system browser kept inside the app.
    static func open(_ url: URL) {
        guard let top = topController(), !(top is SFSafariViewController) else { return }
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = top.view.window?.tintColor ?? top.view.tintColor
        top.present(controller, animated: true)
    }

    /// The screen on top, so the browser opens above sheets and covers too.
    private static func topController() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        var top = window?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }
}
