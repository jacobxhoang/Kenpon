import Foundation
import UIKit
import WebKit

/// Passes Cloudflare's browser check in a hidden web view, so most blocked sources work without asking
/// anything. Checks that want a tap still need "Verify in Browser".
///
/// The view, the window it is put in and the cookie store are the main thread's, so every part
/// of this runs there: it is called from an extension's own thread, which awaits the answer.
@MainActor
final class CloudflareSolver {
    static let shared = CloudflareSolver()

    private var running: [String: Task<Bool, Never>] = [:]
    private var failures: [String: Date] = [:]
    private static let timeout: TimeInterval = 14
    private static let retryAfter: TimeInterval = 120

    /// The page web view, kept for the length of one check.
    private var webViews: [String: WKWebView] = [:]

    /// Whether the site of `url` let the app through. Callers for the same site share one check.
    func solve(_ url: URL) async -> Bool {
        guard let host = url.host(), UIApplication.shared.applicationState == .active else { return false }
        if let task = running[host] { return await task.value }
        if let failed = failures[host], Date().timeIntervalSince(failed) < Self.retryAfter {
            AppLog.debug(.cloudflare, "Skipping the browser check for \(host): another check failed less than \(Int(Self.retryAfter)) s ago")
            return false
        }
        AppLog.info(.cloudflare, "Trying the hidden browser check for \(host)")
        let task = Task { await run(url, host: host) }
        running[host] = task
        let passed = await task.value
        running[host] = nil
        failures[host] = passed ? nil : Date()
        if passed {
            AppLog.info(.cloudflare, "Hidden browser check passed for \(host)")
        } else {
            AppLog.warning(.cloudflare, "Hidden browser check did not pass for \(host)")
        }
        return passed
    }

    /// The reader passed a check by hand: let the next challenge on this site try the hidden
    /// view again instead of skipping straight to the prompt.
    func notePassed(_ url: URL) {
        guard let host = url.host() else { return }
        failures[host] = nil
    }

    private func run(_ url: URL, host: String) async -> Bool {
        let store = ExtensionStore.shared
        await store.removeClearance(for: url)
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844), configuration: configuration)
        webView.customUserAgent = store.userAgent
        webView.isUserInteractionEnabled = false
        webView.accessibilityElementsHidden = true
        webView.alpha = 0.02
        guard let window = Self.window else { return false }
        window.insertSubview(webView, at: 0)
        // Held for the check: a view nothing holds is let go of, and its page stops loading.
        webViews[host] = webView
        defer {
            webViews[host] = nil
            webView.stopLoading()
            webView.removeFromSuperview()
        }
        await seed(webView, from: store, for: url)
        webView.load(URLRequest(url: url))

        let started = Date()
        while Date().timeIntervalSince(started) < Self.timeout {
            try? await Task.sleep(for: .milliseconds(500))
            if Task.isCancelled { return false }
            let cookies = await store.webViewCookies(for: url)
            guard cookies.contains(where: \.isSiteClearance) else { continue }
            do {
                try await store.passCookiesToHost(cookies, for: url)
                return true
            } catch {
                AppLog.error(.cloudflare, "Clearance cookies for \(host) could not be passed on: \(error.localizedDescription)")
                return false
            }
        }
        AppLog.warning(.cloudflare, "Hidden browser check timed out for \(host) after \(Int(Self.timeout)) s")
        return false
    }

    /// Gives the hidden view the host's cookies for the site, so a check that stands in front of
    /// a signed-in page runs as the session that is already remembered.
    private func seed(_ webView: WKWebView, from store: ExtensionStore, for url: URL) async {
        let cookies = await store.hostJarCookies(for: url)
        guard !cookies.isEmpty else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        for cookie in cookies {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                cookieStore.setCookie(cookie) { continuation.resume() }
            }
        }
    }

    private static var window: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
    }
}

extension HTTPCookie {
    /// The cookie a site's browser check sets once it passes: Cloudflare's, or Anubis's proof of work.
    nonisolated var isSiteClearance: Bool {
        ChallengeRules.isClearanceCookie(name: name)
    }
}
