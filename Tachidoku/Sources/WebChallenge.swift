//
//  WebChallenge.swift
//  Yomu
//
//  The browser behind the runtime: a real web view opens the page a site
//  guards, lets its scripts and its verification run, and hands back the
//  cookies it earned — the way Tachimanga gets past Cloudflare.
//

import Foundation
import UIKit
import WebKit

final class WebChallenge {
    static let shared = WebChallenge()

    private init() {}

    /// How long the hidden view waits for a page to clear on its own.
    private static let quietTimeout: TimeInterval = 14

    /// Opens a page for real and waits until its challenge is past. A check the
    /// hidden view can't pass — one that wants a tap, a captcha's box — is
    /// shown over the app for the reader to pass, and the page it comes to is
    /// the answer.
    func solve(url: String, userAgent: String) -> WebChallengeResult? {
        // The work runs on the main actor while this thread waits, so waiting on the main
        // thread would deadlock.
        guard !Thread.isMainThread else { return nil }
        guard let address = URL(string: url) else {
            AppLog.error(.web, "Browser challenge got a bad address: \(url)")
            return nil
        }
        AppLog.info(.web, "Opening \(address.host ?? url) in the browser challenge view")
        let box = OutcomeBox()
        let done = DispatchSemaphore(value: 0)
        Task { @MainActor in
            WebCookieStore.shared.removeClearance(for: address)
            let all: [HTTPCookie] = await withCheckedContinuation { continuation in
                WKWebsiteDataStore.default().httpCookieStore.getAllCookies { cookies in
                    continuation.resume(returning: cookies)
                }
            }
            for cookie in all where ChallengeRules.isClearanceCookie(name: cookie.name) {
                guard ChallengeRules.domainMatches(host: address.host ?? "", cookieDomain: cookie.domain) else { continue }
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    WKWebsiteDataStore.default().httpCookieStore.delete(cookie) { continuation.resume() }
                }
            }
            let quick = await WebChallengePage.open(address: address, userAgent: userAgent, timeout: WebChallenge.quietTimeout)?.result
            if let quick, !quick.isChallenge {
                box.result = quick
            } else {
                box.result = await WebChallengePrompt.shared.ask(address: address, userAgent: userAgent) ?? quick
            }
            done.signal()
        }
        done.wait()
        if let result = box.result {
            AppLog.info(.web, "Browser challenge view answered for \(address.host ?? url): “\(result.title)”, \(result.html.count) characters")
        } else {
            AppLog.warning(.web, "Browser challenge view got no answer for \(address.host ?? url)")
        }
        return box.result
    }

    /// Performs a request inside a real WKWebView after its browser check is past. Cloudflare
    /// may keep refusing URLSession's TLS fingerprint even with the clearance cookie, while a
    /// fetch from the page itself goes through with the browser's own connection and cookies.
    func fetch(
        url: String,
        userAgent: String,
        method: String,
        headers: [String: String],
        body: Data?
    ) -> WebChallengeFetched? {
        guard !Thread.isMainThread else { return nil }
        guard let address = URL(string: url) else {
            AppLog.error(.web, "Browser fetch got a bad address: \(url)")
            return nil
        }
        AppLog.debug(.web, "Browser fetch \(method) \(url)")
        let request = WebChallengeFetchRequest(
            url: url,
            method: method,
            headers: headers,
            body: body
        )
        let box = FetchedBox()
        let done = DispatchSemaphore(value: 0)
        Task { @MainActor in
            var opened = await WebChallengePage.open(
                address: address,
                userAgent: userAgent,
                timeout: WebChallenge.quietTimeout,
                fetch: request
            )
            if opened?.fetched == nil, opened?.result.isChallenge != false {
                _ = await WebChallengePrompt.shared.ask(address: address, userAgent: userAgent)
                opened = await WebChallengePage.open(
                    address: address,
                    userAgent: userAgent,
                    timeout: WebChallenge.quietTimeout,
                    fetch: request
                )
            }
            box.result = opened?.fetched
            done.signal()
        }
        done.wait()
        if let result = box.result {
            AppLog.info(.web, "Browser fetch \(method) \(url) answered HTTP \(result.code), \(result.body.count) bytes")
        } else {
            AppLog.warning(.web, "Browser fetch \(method) \(url) got no answer")
        }
        return box.result
    }
}

private struct WebChallengeFetchRequest {
    var url: String
    var method: String
    var headers: [String: String]
    var body: Data?
}

private struct WebChallengeOpened {
    var result: WebChallengeResult
    var fetched: WebChallengeFetched?
}

private final class OutcomeBox: @unchecked Sendable {
    var result: WebChallengeResult?
}

private final class FetchedBox: @unchecked Sendable {
    var result: WebChallengeFetched?
}

/// One page, loaded for real in WebKit.
@MainActor
private final class WebChallengePage: NSObject, WKNavigationDelegate, WKUIDelegate {
    private let webView: WKWebView

    private init(webView: WKWebView) {
        self.webView = webView
    }

    static func open(
        address: URL,
        userAgent: String,
        timeout: TimeInterval = 30,
        fetch: WebChallengeFetchRequest? = nil
    ) async -> WebChallengeOpened? {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore.default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = WKWebView(
            frame: CGRect(x: 0, y: 0, width: 1280, height: 1600),
            configuration: configuration
        )
        webView.customUserAgent = userAgent

        let page = WebChallengePage(webView: webView)
        webView.navigationDelegate = page
        webView.uiDelegate = page

        // The page has to be in the window to be treated as live: a web view
        // no one laid out gets its timers and frames throttled, and a
        // challenge that runs on either never clears.
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIApplication.shared.keyWindow
        if let window {
            webView.frame = CGRect(x: -2_000, y: 0, width: 1280, height: 1600)
            webView.alpha = 0.01
            window.addSubview(webView)
        }
        defer { webView.removeFromSuperview() }

        await page.seedCookies(for: address)
        let hostCookies = await ExtensionStore.shared.hostJarCookies(for: address)
        if !hostCookies.isEmpty {
            await page.seed(hostCookies)
        }
        webView.load(URLRequest(url: address))

        let past = await page.waitUntilPast(host: address.host ?? "", deadline: Date().addingTimeInterval(timeout))
        var fetched: WebChallengeFetched?
        if let fetch, past {
            fetched = await page.performFetch(fetch)
        }
        let html = (await page.evaluate("document.documentElement.outerHTML")) as? String ?? ""
        let title = (await page.evaluate("document.title")) as? String ?? ""
        let cookies = await page.cookies()
        webView.stopLoading()

        guard past || !html.isEmpty else { return nil }
        let result = WebChallengeResult(
            html: html,
            title: title,
            finalURL: webView.url?.absoluteString ?? address.absoluteString,
            cookies: cookies
        )
        return WebChallengeOpened(result: result, fetched: fetched)
    }

    /// Runs a fetch in the page's own JavaScript world: same origin, same cookies, same
    /// network stack the site just accepted.
    func performFetch(_ request: WebChallengeFetchRequest) async -> WebChallengeFetched? {
        let script = """
        const options = {
            method: fetchMethod,
            headers: fetchHeaders,
            credentials: 'include',
            redirect: 'follow'
        };
        if (fetchBodyBase64) {
            const binary = atob(fetchBodyBase64);
            const bytes = new Uint8Array(binary.length);
            for (let index = 0; index < binary.length; index++) bytes[index] = binary.charCodeAt(index);
            options.body = bytes;
        }
        const response = await fetch(fetchUrl, options);
        const buffer = await response.arrayBuffer();
        const data = new Uint8Array(buffer);
        let binary = '';
        const chunk = 0x8000;
        for (let index = 0; index < data.length; index += chunk) {
            binary += String.fromCharCode.apply(null, data.subarray(index, index + chunk));
        }
        const headerList = [];
        response.headers.forEach(function (value, key) { headerList.push([key, value]); });
        return {
            status: response.status,
            url: response.url,
            headers: headerList,
            body: binary ? btoa(binary) : ''
        };
        """
        let arguments: [String: Any] = [
            "fetchUrl": request.url,
            "fetchMethod": request.method,
            "fetchHeaders": request.headers,
            "fetchBodyBase64": request.body?.base64EncodedString() ?? "",
        ]
        let value: Any? = await withCheckedContinuation { continuation in
            webView.callAsyncJavaScript(script, arguments: arguments, in: nil, in: .page) { result in
                switch result {
                case .success(let value): continuation.resume(returning: value)
                case .failure: continuation.resume(returning: nil)
                }
            }
        }
        guard let dictionary = value as? [String: Any],
              let status = dictionary["status"] as? Int
        else { return nil }
        let headers = (dictionary["headers"] as? [[Any]] ?? []).compactMap { pair -> (String, String)? in
            guard pair.count >= 2, let key = pair[0] as? String, let value = pair[1] as? String else { return nil }
            return (key, value)
        }
        let encoded = dictionary["body"] as? String ?? ""
        return WebChallengeFetched(
            code: status,
            headers: headers,
            body: Data(base64Encoded: encoded) ?? Data(),
            url: dictionary["url"] as? String ?? request.url
        )
    }

    /// Puts the cookies the runtime already holds in front of the page, so a
    /// remembered login or a challenge cleared before is there from the start.
    func seedCookies(for address: URL) async {
        let existing = WebCookieStore.shared.cookies(for: address).compactMap { stored -> HTTPCookie? in
            var properties: [HTTPCookiePropertyKey: Any] = [
                .name: stored.name,
                .value: stored.value,
                .domain: stored.domain.isEmpty ? (address.host ?? "") : stored.domain,
                .path: stored.path,
            ]
            if let expires = stored.expiresAt {
                properties[.expires] = Date(timeIntervalSince1970: expires)
            }
            if stored.secure {
                properties[HTTPCookiePropertyKey("Secure")] = "TRUE"
            }
            return HTTPCookie(properties: properties)
        }
        await seed(existing)
    }

    private func seed(_ cookies: [HTTPCookie]) async {
        guard !cookies.isEmpty else { return }
        let store = webView.configuration.websiteDataStore.httpCookieStore
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let group = DispatchGroup()
            for cookie in cookies {
                group.enter()
                store.setCookie(cookie) { group.leave() }
            }
            group.notify(queue: .main) { continuation.resume() }
        }
    }

    private func evaluate(_ script: String) async -> Any? {
        await withCheckedContinuation { (continuation: CheckedContinuation<Any?, Never>) in
            webView.evaluateJavaScript(script) { value, _ in
                continuation.resume(returning: value)
            }
        }
    }

    private func cookies() async -> [StoredCookie] {
        let all: [HTTPCookie] = await withCheckedContinuation { continuation in
            webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
                continuation.resume(returning: cookies)
            }
        }
        return all.map { WebCookieStore.stored($0) }
    }

    /// Waits for the page to settle past whatever stood in front of it: the
    /// challenge titles, then a beat on the page that finally loads. A check that
    /// shows a captcha box is handed back early, for the visible prompt to finish.
    private func waitUntilPast(host: String, deadline: Date) async -> Bool {
        let started = Date()
        var settledAt: Date?
        while Date() < deadline {
            try? await Task.sleep(nanoseconds: 400_000_000)
            let title = (await evaluate("document.title")) as? String ?? ""
            let ready = (await evaluate("document.readyState")) as? String ?? ""
            let challenged = ChallengeRules.isChallengeTitle(title)
            if challenged, Date().timeIntervalSince(started) > 6, await showsCaptchaWidget() {
                return false
            }
            if ready == "complete", !challenged, !webView.isLoading {
                if settledAt == nil { settledAt = Date() }
                if let settledAt, Date().timeIntervalSince(settledAt) > 1.0 {
                    return true
                }
            } else {
                settledAt = nil
            }
        }
        return false
    }

    /// Whether the page is showing a captcha frame (Cloudflare Turnstile, hCaptcha or reCAPTCHA)
    /// that may want a tap.
    private func showsCaptchaWidget() async -> Bool {
        let script = """
        !!document.querySelector(
            'iframe[src*="challenges.cloudflare.com"], iframe[src*="hcaptcha"], iframe[src*="recaptcha"]'
        )
        """
        let value = await evaluate(script)
        if let flag = value as? Bool { return flag }
        if let number = value as? NSNumber { return number.boolValue }
        return false
    }

    // MARK: - WKUIDelegate: a dialog is answered, never left waiting

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        completionHandler(true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        completionHandler(defaultText)
    }

    // MARK: - WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        decisionHandler(.allow)
    }
}
