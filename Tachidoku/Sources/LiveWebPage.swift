//
//  LiveWebPage.swift
//  Yomu
//
//  A page an extension opened, run for real: WKWebView executes the site's own JavaScript,
//  the extension's Java interfaces hear what the page sends them, and the interpreter reads
//  the values the script answers with. Sources that sign their requests with the site's
//  script — MangaFire's keys are made only there — need exactly this.
//

import Foundation
import UIKit
import WebKit

/// One page, held on the main thread, answered on the extension's own thread.
final class HostLivePage: NSObject, LiveWebPage, WKNavigationDelegate, WKScriptMessageHandler {
    private let webView: WKWebView
    private var events: [WebPageEvent] = []
    private let eventLock = NSLock()
    private var finished = false
    private var lastActivity = Date()

    private init(frame: CGRect, configuration: WKWebViewConfiguration) {
        webView = WKWebView(frame: frame, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        webView.isUserInteractionEnabled = false
        webView.accessibilityElementsHidden = true
        webView.alpha = 0.01
    }

    /// Opens a page: made on the main thread, handed back to the extension's own thread, which
    /// waits for the answer.
    static func open() -> LiveWebPage? {
        var page: HostLivePage?
        let make = {
            let configuration = WKWebViewConfiguration()
            configuration.websiteDataStore = .default()
            configuration.defaultWebpagePreferences.allowsContentJavaScript = true
            configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
            let created = HostLivePage(
                frame: CGRect(x: 0, y: 0, width: 1024, height: 1366),
                configuration: configuration
            )
            created.attach()
            page = created
        }
        if Thread.isMainThread {
            MainActor.assumeIsolated { make() }
        } else {
            DispatchQueue.main.sync { MainActor.assumeIsolated { make() } }
        }
        return page
    }

    /// WebKit throttles a view no window holds: the page lives behind everything else while it
    /// runs, the way the extension runtime's own web views do.
    private func attach() {
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) else { return }
        window.insertSubview(webView, at: 0)
    }

    // MARK: - Loading

    func loadHTML(_ html: String, base: String, userAgent: String, interfaces: [String]) {
        run {
            self.install(interfaces: interfaces)
            self.webView.customUserAgent = userAgent.isEmpty ? nil : userAgent
            self.finished = false
            self.lastActivity = Date()
            let target = URL(string: base) ?? URL(string: "about:blank")
            self.seedCookies(for: target) {
                self.webView.loadHTMLString(html, baseURL: target)
            }
        }
    }

    func loadAddress(_ address: String, userAgent: String, interfaces: [String], headers: [String: String]) {
        run {
            self.install(interfaces: interfaces)
            self.webView.customUserAgent = userAgent.isEmpty ? nil : userAgent
            guard let url = URL(string: address) else { return }
            self.finished = false
            self.lastActivity = Date()
            var request = URLRequest(url: url)
            if !userAgent.isEmpty { request.setValue(userAgent, forHTTPHeaderField: "User-Agent") }
            for (name, value) in headers where request.value(forHTTPHeaderField: name) == nil {
                request.setValue(value, forHTTPHeaderField: name)
            }
            self.seedCookies(for: url) {
                self.webView.load(request)
            }
        }
    }

    /// Puts the cookies the app already holds in front of the page, so a remembered sign-in
    /// or clearance is there before the site's first script runs.
    private func seedCookies(for url: URL?, _ load: @escaping @MainActor () -> Void) {
        guard let url, !(url.absoluteString == "about:blank") else {
            load()
            return
        }
        let cookies = WebCookieStore.shared.cookies(for: url).compactMap(Self.httpCookie)
        guard !cookies.isEmpty else {
            load()
            return
        }
        let store = webView.configuration.websiteDataStore.httpCookieStore
        let group = DispatchGroup()
        for cookie in cookies {
            group.enter()
            store.setCookie(cookie) { group.leave() }
        }
        group.notify(queue: .main) {
            MainActor.assumeIsolated { load() }
        }
    }

    private static func httpCookie(_ cookie: StoredCookie) -> HTTPCookie? {
        var properties: [HTTPCookiePropertyKey: Any] = [
            .name: cookie.name,
            .value: cookie.value,
            .domain: cookie.domain.isEmpty ? "" : cookie.domain,
            .path: cookie.path.isEmpty ? "/" : cookie.path,
        ]
        if let expires = cookie.expiresAt {
            properties[.expires] = Date(timeIntervalSince1970: expires)
        }
        if cookie.secure { properties[.secure] = "TRUE" }
        if cookie.httpOnly { properties[HTTPCookiePropertyKey("HttpOnly")] = "TRUE" }
        return HTTPCookie(properties: properties)
    }

    /// Gives the page a shim for each interface the extension registered, so the site's script
    /// calls `bridge.postMessage(...)` exactly as it would on Android, and every call comes back
    /// here as a message the extension's own object hears.
    private func install(interfaces names: [String]) {
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()
        controller.removeAllScriptMessageHandlers()
        guard !names.isEmpty else { return }
        controller.add(self, name: "yomuInterface")

        let list = names.map { "\"\($0)\"" }.joined(separator: ",")
        let shim = """
        (function () {
            var names = [\(list)];
            names.forEach(function (name) {
                var handler = function (method) {
                    return function () {
                        try {
                            window.webkit.messageHandlers.yomuInterface.postMessage({
                                interface: name,
                                method: method,
                                arguments: Array.prototype.slice.call(arguments)
                            });
                        } catch (e) {}
                    };
                };
                var target = {};
                var proxy = new Proxy(target, {
                    get: function (object, method) {
                        if (typeof method !== 'string') return undefined;
                        if (!object[method]) object[method] = handler(method);
                        return object[method];
                    }
                });
                try {
                    Object.defineProperty(window, name, { value: proxy, writable: true, configurable: true });
                } catch (e) {
                    window[name] = proxy;
                }
            });
        })();
        """
        controller.addUserScript(WKUserScript(
            source: shim,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        ))
    }

    // MARK: - Answering

    func evaluate(_ script: String) -> String {
        // The script is run on the main thread and this thread waits for its answer.
        guard !Thread.isMainThread else { return "null" }
        var answer = "null"
        let semaphore = DispatchSemaphore(value: 0)
        DispatchQueue.main.async {
            self.webView.evaluateJavaScript(script) { value, error in
                defer { semaphore.signal() }
                guard error == nil else { return }
                answer = Self.json(value)
            }
        }
        // A script that never answers — a promise that never settles — must not hold the
        // extension's thread: the answer is null and the page carries on.
        _ = semaphore.wait(timeout: .now() + 5)
        return answer
    }

    func cookies() -> [StoredCookie] {
        guard !Thread.isMainThread else { return [] }
        var all: [HTTPCookie] = []
        let semaphore = DispatchSemaphore(value: 0)
        DispatchQueue.main.async {
            self.webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
                all = cookies
                semaphore.signal()
            }
        }
        guard semaphore.wait(timeout: .now() + 3) == .success else { return [] }
        return all.map(WebCookieStore.stored)
    }

    func title() -> String {
        var text = ""
        run { text = self.webView.title ?? "" }
        return text
    }

    func html() -> String {
        Self.text(of: evaluate("document.documentElement.outerHTML"))
    }

    func drainEvents() -> [WebPageEvent] {
        eventLock.lock()
        defer { eventLock.unlock() }
        let items = events
        events = []
        return items
    }

    /// Waits for the page to fetch, run its scripts and go quiet: one still loading gets a
    /// little more time, and one that has settled answers at once.
    func settle(timeout: TimeInterval) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            var loading = false
            var quiet = false
            run {
                loading = self.webView.isLoading
                quiet = Date().timeIntervalSince(self.lastActivity) > 0.35
            }
            if !loading && quiet && finished { return }
            if !loading && quiet { finished = true }
            Thread.sleep(forTimeInterval: 0.1)
        }
    }

    func stop() {
        run {
            self.webView.stopLoading()
            self.webView.removeFromSuperview()
        }
    }

    /// Runs work on the main thread, whatever thread the caller is on.
    private func run(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated { work() }
        } else {
            DispatchQueue.main.sync { MainActor.assumeIsolated { work() } }
        }
    }

    /// A value as Android's evaluateJavascript gives it: JSON text.
    private static func json(_ value: Any?) -> String {
        guard let value, !(value is NSNull) else { return "null" }
        if JSONSerialization.isValidJSONObject([value]),
           let data = try? JSONSerialization.data(withJSONObject: [value], options: [.fragmentsAllowed]),
           let text = String(data: data, encoding: .utf8) {
            return String(text.dropFirst().dropLast())
        }
        if let text = value as? String {
            if let data = try? JSONSerialization.data(withJSONObject: [text], options: [.fragmentsAllowed]),
               let encoded = String(data: data, encoding: .utf8) {
                return String(encoded.dropFirst().dropLast())
            }
            return "\"\""
        }
        return "null"
    }

    /// The text a JSON string answer stands for.
    private static func text(of json: String) -> String {
        guard json != "null", let data = json.data(using: .utf8),
              let value = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        else { return "" }
        if let text = value as? String { return text }
        return json
    }

    // MARK: - Navigation and messages

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation?) {
        lastActivity = Date()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
        finished = true
        lastActivity = Date()
        let address = webView.url
        Task { [weak self] in
            await WebCookieStore.shared.importFromWebKit()
            guard let address = address ?? self?.webView.url else { return }
            let cookies = await ExtensionStore.shared.webViewCookies(for: address)
            for cookie in cookies { WebCookieStore.shared.store(WebCookieStore.stored(cookie)) }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        finished = true
        lastActivity = Date()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
        finished = true
        lastActivity = Date()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        lastActivity = Date()
        guard let body = message.body as? [String: Any],
              let name = body["interface"] as? String,
              let method = body["method"] as? String
        else { return }
        let arguments = body["arguments"] as? [Any] ?? []
        let text = (try? JSONSerialization.data(withJSONObject: arguments, options: [.fragmentsAllowed]))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        eventLock.lock()
        events.append(WebPageEvent(interface: name, method: method, arguments: text))
        eventLock.unlock()
    }
}
