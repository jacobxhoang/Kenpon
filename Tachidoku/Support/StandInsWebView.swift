//
//  StandInsWebView.swift
//  Yomu
//
//  Stand-ins for android.webkit: a WebView an extension opens a guarded page
//  in, which really loads through the app's browser view, and the clients it
//  reports that page to — how Tachimanga lets an extension's own verification
//  and login pages run.
//

import Foundation

final class NativeWebSettings {
    var javaScriptEnabled = true
    var domStorageEnabled = true
    var databaseEnabled = true
    var userAgentString: String?
    var loadWithOverviewMode = true
    var useWideViewPort = true
    var supportZoom = true
    var builtInZoomControls = false
    var javaScriptCanOpenWindowsAutomatically = true
    var mixedContentMode = 0
    var cacheMode = -1
}

final class NativeWebView {
    var url = ""
    var title = ""
    var html = ""
    var userAgent: String
    var client: UInt32 = 0
    var chromeClient: UInt32 = 0
    var settings = NativeWebSettings()
    var destroyed = false
    /// The Java objects the page may call, by the name it calls them by.
    var interfaces: [String: UInt32] = [:]
    /// The page as the app really runs it, when it can.
    var page: LiveWebPage?

    init(userAgent: String) {
        self.userAgent = userAgent
    }
}

extension VirtualMachine {
    func webView(_ arguments: [UInt32], _ index: Int, _ name: String) throws -> NativeWebView {
        guard let view = payload(at: handle(arguments, index), as: NativeWebView.self) else {
            throw InterpreterError.malformed("\(name) on a value that is not a WebView")
        }
        return view
    }

    func webSettings(_ arguments: [UInt32], _ index: Int, _ name: String) throws -> NativeWebSettings {
        guard let settings = payload(at: handle(arguments, index), as: NativeWebSettings.self) else {
            throw InterpreterError.malformed("\(name) on a value that is not WebSettings")
        }
        return settings
    }

    /// The JSON a ValueCallback receives for a JavaScript result.
    func jsonLiteral(_ value: Any?) -> String {
        guard let value else { return "null" }
        if let data = try? JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed]),
           let text = String(data: data, encoding: .utf8) {
            return text
        }
        return "null"
    }

    func installWebViewStandIns() {
        let baseUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"

        for constructor in [
            "android.webkit.WebView.<init>(Landroid/content/Context;)V",
            "android.webkit.WebView.<init>(Landroid/content/Context;Landroid/util/AttributeSet;)V",
            "android.webkit.WebView.<init>(Landroid/content/Context;Landroid/util/AttributeSet;I)V",
            "android.webkit.WebView.<init>(Landroid/content/Context;Landroid/util/AttributeSet;II)V",
        ] {
            register(constructor) { vm, args in
                guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("WebView.<init>") }
                vm.foreign[vm.handle(args, 0)] = NativeWebView(userAgent: vm.webUserAgent ?? baseUserAgent)
                return .void
            }
        }
        register("android.webkit.WebViewClient.<init>()V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("WebViewClient.<init>") }
            return .void
        }
        register("android.webkit.WebChromeClient.<init>()V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("WebChromeClient.<init>") }
            return .void
        }

        register("android.webkit.WebView.setWebViewClient(Landroid/webkit/WebViewClient;)V") { vm, args in
            try vm.webView(args, 0, "WebView.setWebViewClient").client = vm.handle(args, 1)
            return .void
        }
        // A Java object the page may call: `bridge.postMessage(...)` in the site's own script.
        // The object is kept by the name the page uses, and the page is given a shim for it.
        for descriptor in [
            "addJavascriptInterface(Ljava/lang/Object;Ljava/lang/String;)V",
            "addJavascriptInterface(Ljava/lang/Object;Ljava/lang/String;)V",
        ] {
            register("android.webkit.WebView.\(descriptor)") { vm, args in
                let view = try vm.webView(args, 0, "WebView.addJavascriptInterface")
                let name = vm.text(args, 2)
                guard !name.isEmpty else { return .void }
                view.interfaces[name] = vm.handle(args, 1)
                return .void
            }
        }
        register("android.webkit.WebView.removeJavascriptInterface(Ljava/lang/String;)V") { vm, args in
            let view = try vm.webView(args, 0, "WebView.removeJavascriptInterface")
            view.interfaces[vm.text(args, 1)] = nil
            return .void
        }
        register("android.webkit.WebView.setWebChromeClient(Landroid/webkit/WebChromeClient;)V") { vm, args in
            try vm.webView(args, 0, "WebView.setWebChromeClient").chromeClient = vm.handle(args, 1)
            return .void
        }
        register("android.webkit.WebView.getSettings()Landroid/webkit/WebSettings;") { vm, args in
            let view = try vm.webView(args, 0, "WebView.getSettings")
            return .object(vm.allocateForeign("android.webkit.WebSettings", view.settings))
        }
        register("android.webkit.WebView.loadUrl(Ljava/lang/String;)V") { vm, args in
            vm.loadWebView(vm.handle(args, 0), address: vm.text(args, 1), headers: [:])
            return .void
        }
        register("android.webkit.WebView.loadUrl(Ljava/lang/String;Ljava/util/Map;)V") { vm, args in
            var headers: [String: String] = [:]
            if let map = vm.payload(at: vm.handle(args, 2), as: NativeMap.self) {
                for (key, value) in map.entries {
                    let name = vm.string(at: map.keyHandles[key] ?? 0) ?? key
                    headers[name] = vm.string(at: value) ?? vm.textOf(value)
                }
            }
            vm.loadWebView(vm.handle(args, 0), address: vm.text(args, 1), headers: headers)
            return .void
        }
        register("android.webkit.WebView.postUrl(Ljava/lang/String;[B)V") { vm, args in
            vm.loadWebView(vm.handle(args, 0), address: vm.text(args, 1), headers: [:])
            return .void
        }
        register("android.webkit.WebView.loadData(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V") { vm, args in
            vm.showWebView(vm.handle(args, 0), html: vm.text(args, 1))
            return .void
        }
        register("android.webkit.WebView.loadDataWithBaseURL(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V") { vm, args in
            let view = try vm.webView(args, 0, "WebView.loadDataWithBaseURL")
            let base = vm.string(at: vm.handle(args, 1)) ?? ""
            if !base.isEmpty { view.url = base }
            vm.showWebView(vm.handle(args, 0), html: vm.text(args, 2))
            return .void
        }
        register("android.webkit.WebView.evaluateJavascript(Ljava/lang/String;Landroid/webkit/ValueCallback;)V") { vm, args in
            let view = try vm.webView(args, 0, "WebView.evaluateJavascript")
            let script = vm.text(args, 1)
            let callback = vm.handle(args, 2)
            // A live page answers with its own JavaScript engine; a page the app only fetched
            // answers the few reads an extension checks it with.
            let answer = view.page?.evaluate(script) ?? vm.webViewScript(view, script: script)
            vm.pumpPageEvents(view, handle: vm.handle(args, 0))
            if callback != 0 {
                // Android hands the callback JSON text: a string comes quoted and escaped.
                let literal: String
                if view.page != nil, let text = answer as? String {
                    literal = text
                } else {
                    literal = vm.jsonLiteral(answer)
                }
                _ = try? vm.call(
                    method: "onReceiveValue",
                    descriptor: "(Ljava/lang/Object;)V",
                    on: callback,
                    arguments: [.object(vm.stringHandle(literal))]
                )
            }
            return .void
        }
        register("android.webkit.WebView.post(Ljava/lang/Runnable;)Z") { vm, args in
            let runnable = vm.handle(args, 1)
            _ = try? vm.call(method: "run", descriptor: "()V", on: runnable, arguments: [])
            return .int(1)
        }
        register("android.webkit.WebView.reload()V") { vm, args in
            if let view = vm.payload(at: vm.handle(args, 0), as: NativeWebView.self), !view.url.isEmpty {
                vm.loadWebView(vm.handle(args, 0), address: view.url, headers: [:])
            }
            return .void
        }
        register("android.webkit.WebView.stopLoading()V") { _, _ in .void }
        register("android.webkit.WebView.destroy()V") { vm, args in
            if let view = vm.payload(at: vm.handle(args, 0), as: NativeWebView.self) { view.destroyed = true }
            return .void
        }
        register("android.webkit.WebView.clearCache(Z)V") { _, _ in .void }
        register("android.webkit.WebView.clearHistory()V") { _, _ in .void }
        register("android.webkit.WebView.clearFormData()V") { _, _ in .void }
        register("android.webkit.WebView.setBackgroundColor(I)V") { _, _ in .void }
        register("android.webkit.WebView.setInitialScale(I)V") { _, _ in .void }
        register("android.webkit.WebView.setVisibility(I)V") { _, _ in .void }
        register("android.webkit.WebView.requestFocus()Z") { _, _ in .int(1) }
        register("android.webkit.WebView.getUrl()Ljava/lang/String;") { vm, args in
            guard let view = vm.payload(at: vm.handle(args, 0), as: NativeWebView.self) else { return .object(0) }
            return view.url.isEmpty ? .object(0) : .object(vm.stringHandle(view.url))
        }
        register("android.webkit.WebView.getOriginalUrl()Ljava/lang/String;") { vm, args in
            guard let view = vm.payload(at: vm.handle(args, 0), as: NativeWebView.self) else { return .object(0) }
            return view.url.isEmpty ? .object(0) : .object(vm.stringHandle(view.url))
        }
        register("android.webkit.WebView.getTitle()Ljava/lang/String;") { vm, args in
            guard let view = vm.payload(at: vm.handle(args, 0), as: NativeWebView.self) else { return .object(0) }
            return view.title.isEmpty ? .object(0) : .object(vm.stringHandle(view.title))
        }
        register("android.webkit.WebView.getProgress()I") { _, _ in .int(100) }

        let settings = "android.webkit.WebSettings"
        register("\(settings).setJavaScriptEnabled(Z)V") { vm, args in
            try vm.webSettings(args, 0, "WebSettings.setJavaScriptEnabled").javaScriptEnabled = vm.int(args, 1) != 0
            return .void
        }
        register("\(settings).setDomStorageEnabled(Z)V") { vm, args in
            try vm.webSettings(args, 0, "WebSettings.setDomStorageEnabled").domStorageEnabled = vm.int(args, 1) != 0
            return .void
        }
        register("\(settings).setDatabaseEnabled(Z)V") { vm, args in
            try vm.webSettings(args, 0, "WebSettings.setDatabaseEnabled").databaseEnabled = vm.int(args, 1) != 0
            return .void
        }
        register("\(settings).setUserAgentString(Ljava/lang/String;)V") { vm, args in
            let settings = try vm.webSettings(args, 0, "WebSettings.setUserAgentString")
            settings.userAgentString = vm.handle(args, 1) == 0 ? nil : vm.text(args, 1)
            return .void
        }
        register("\(settings).getUserAgentString()Ljava/lang/String;") { vm, args in
            let settings = try vm.webSettings(args, 0, "WebSettings.getUserAgentString")
            return .object(vm.stringHandle(settings.userAgentString ?? vm.webUserAgent ?? baseUserAgent))
        }
        for method in [
            "setLoadWithOverviewMode", "setUseWideViewPort", "setSupportZoom", "setBuiltInZoomControls",
            "setJavaScriptCanOpenWindowsAutomatically", "setDisplayZoomControls", "setAllowFileAccess",
            "setAllowContentAccess", "setMediaPlaybackRequiresUserGesture", "setSaveFormData",
            "setAppCacheEnabled", "setLoadsImagesAutomatically", "setBlockNetworkImage",
            "setSupportMultipleWindows", "setAllowFileAccessFromFileURLs", "setAllowUniversalAccessFromFileURLs",
            "setOffscreenPreRaster", "setSafeBrowsingEnabled", "setGeolocationEnabled", "setNeedInitialFocus",
            "setBlockNetworkLoads",
            "setAllowMixedContent", "setForceDarkAllowed", "setAlgorithmicDarkeningAllowed",
            "setShowExpandButtons", "setSavePassword", "setEnableSmoothTransition", "setTextAutosizingEnabled",
        ] {
            register("\(settings).\(method)(Z)V") { _, _ in .void }
        }
        for (method, type) in [
            ("setMixedContentMode", "I"), ("setCacheMode", "I"), ("setTextZoom", "I"),
            ("setDefaultFontSize", "I"), ("setDefaultFixedFontSize", "I"), ("setMinimumFontSize", "I"),
            ("setMinimumLogicalFontSize", "I"), ("setForceDark", "I"),
            ("setDefaultTextEncodingName", "Ljava/lang/String;"),
            ("setStandardFontFamily", "Ljava/lang/String;"), ("setFixedFontFamily", "Ljava/lang/String;"),
            ("setSansSerifFontFamily", "Ljava/lang/String;"), ("setSerifFontFamily", "Ljava/lang/String;"),
            ("setCursiveFontFamily", "Ljava/lang/String;"), ("setFantasyFontFamily", "Ljava/lang/String;"),
            ("setLayoutAlgorithm", "Landroid/webkit/WebSettings$LayoutAlgorithm;"),
            ("setPluginState", "Landroid/webkit/WebSettings$PluginState;"),
            ("setRenderPriority", "Landroid/webkit/WebSettings$RenderPriority;"),
        ] {
            register("\(settings).\(method)(\(type))V") { _, _ in .void }
        }
        for method in ["setDatabasePath", "setGeolocationDatabasePath", "setAppCachePath"] {
            register("\(settings).\(method)(Ljava/lang/String;)V") { _, _ in .void }
        }
        register("\(settings).getJavaScriptEnabled()Z") { _, _ in .int(1) }
        register("\(settings).getDomStorageEnabled()Z") { _, _ in .int(1) }
        register("\(settings).getLoadsImagesAutomatically()Z") { _, _ in .int(1) }

        register("android.webkit.WebView.setDownloadListener(Landroid/webkit/DownloadListener;)V") { _, _ in .void }
        register("android.webkit.WebView.setFindListener(Landroid/webkit/FindListener;)V") { _, _ in .void }
        register("android.webkit.WebView.setHorizontalScrollBarEnabled(Z)V") { _, _ in .void }
        register("android.webkit.WebView.setVerticalScrollBarEnabled(Z)V") { _, _ in .void }
        register("android.webkit.WebView.setLayerType(ILandroid/graphics/Paint;)V") { _, _ in .void }
        register("android.webkit.WebView.setWebContentsDebuggingEnabled(Z)V") { _, _ in .void }
        register("android.webkit.WebView.canGoBack()Z") { _, _ in .int(0) }
        register("android.webkit.WebView.canGoForward()Z") { _, _ in .int(0) }
        register("android.webkit.WebView.goBack()V") { _, _ in .void }
        register("android.webkit.WebView.goForward()V") { _, _ in .void }
        register("android.webkit.WebView.getFavicon()Landroid/graphics/Bitmap;") { _, _ in .object(0) }
        register("android.webkit.WebView.getCertificate()Landroid/net/http/SslCertificate;") { _, _ in .object(0) }
        register("android.webkit.WebView.getHitTestResult()Landroid/webkit/WebView$HitTestResult;") { _, _ in .object(0) }
        register("android.webkit.WebView.isVerticalScrollBarEnabled()Z") { _, _ in .int(0) }
        register("android.webkit.WebView.isHorizontalScrollBarEnabled()Z") { _, _ in .int(0) }
        register("android.webkit.WebView.pageUp(Z)Z") { _, _ in .int(0) }
        register("android.webkit.WebView.pageDown(Z)Z") { _, _ in .int(0) }
        register("android.webkit.WebView.clearSslPreferences()V") { _, _ in .void }
        register("android.webkit.WebView.clearMatches()V") { _, _ in .void }
        register("android.webkit.WebView.setOverScrollMode(I)V") { _, _ in .void }
        register("android.webkit.WebView.setScrollBarStyle(I)V") { _, _ in .void }
        register("android.webkit.WebView.setPadding(IIII)V") { _, _ in .void }
        register("android.webkit.WebView.saveState(Landroid/os/Bundle;)Landroid/webkit/WebBackForwardList;") { _, _ in .object(0) }
        register("android.webkit.WebView.restoreState(Landroid/os/Bundle;)Landroid/webkit/WebBackForwardList;") { _, _ in .object(0) }
        register("android.webkit.WebView.getSettings()Landroid/webkit/WebSettings;") { vm, args in
            let view = try vm.webView(args, 0, "WebView.getSettings")
            return .object(vm.allocateForeign("android.webkit.WebSettings", view.settings))
        }
    }

    /// Loads a page the way the WebView would: for real through the app's browser view, so the
    /// site's scripts run — and, when the extension gave the page Java objects to call, they hear
    /// what it sends them before the call returns, which is how a source that signs its requests
    /// with the site's own script gets its keys.
    func loadWebView(_ handle: UInt32, address: String, headers: [String: String] = [:]) {
        guard let view = payload(at: handle, as: NativeWebView.self) else { return }
        view.url = address
        view.html = ""
        let userAgent = view.settings.userAgentString ?? view.userAgent

        if let makePage = makeLivePage, let page = makePage() {
            view.page = page
            page.loadAddress(address, userAgent: userAgent, interfaces: Array(view.interfaces.keys), headers: headers)
            page.settle(timeout: Self.pageTimeout)
            exportCookies(from: page)
            view.html = page.html()
            view.title = page.title()
            notifyWebClient(view, handle: handle, started: true)
            pumpPageEvents(view, handle: handle)
            notifyWebClient(view, handle: handle, started: false)
            return
        }

        if let solve = webChallenge, let outcome = solve(address, userAgent) {
            view.html = outcome.html
            view.title = outcome.title
            if !outcome.finalURL.isEmpty { view.url = outcome.finalURL }
            for cookie in outcome.cookies {
                WebCookieStore.shared.store(cookie)
            }
        }
        notifyWebClient(view, handle: handle, started: true)
        notifyWebClient(view, handle: handle, started: false)
    }

    /// Hands the page's cookies to the store every request and later page reads.
    private func exportCookies(from page: LiveWebPage) {
        for cookie in page.cookies() {
            WebCookieStore.shared.store(cookie)
        }
        WebCookieStore.shared.syncFromWebKitIfNeeded(maxAge: 0)
    }

    /// Shows HTML the extension handed over instead of a page from the web. A page built this
    /// way is where a source's own signing script runs.
    func showWebView(_ handle: UInt32, html: String) {
        guard let view = payload(at: handle, as: NativeWebView.self) else { return }
        view.html = html

        if let makePage = makeLivePage, let page = makePage() {
            view.page = page
            page.loadHTML(
                html,
                base: view.url,
                userAgent: view.settings.userAgentString ?? view.userAgent,
                interfaces: Array(view.interfaces.keys)
            )
            page.settle(timeout: Self.pageTimeout)
            exportCookies(from: page)
            notifyWebClient(view, handle: handle, started: true)
            pumpPageEvents(view, handle: handle)
            notifyWebClient(view, handle: handle, started: false)
            return
        }

        notifyWebClient(view, handle: handle, started: true)
        notifyWebClient(view, handle: handle, started: false)
    }

    /// How long a page is given to run the script the extension put in it.
    private static let pageTimeout: TimeInterval = 12

    /// Sends the page's messages to the Java objects that asked to hear them, running the
    /// extension's own code for each call as the page's thread would.
    func pumpPageEvents(_ view: NativeWebView, handle: UInt32) {
        guard let page = view.page else { return }
        for event in page.drainEvents() {
            guard let target = view.interfaces[event.interface], target != 0 else { continue }
            let text = stringHandle(event.argumentsText(event.arguments))
            for descriptor in ["(Ljava/lang/String;)V", "(Ljava/lang/Object;)V"] {
                if responds(to: event.method, descriptor: descriptor, on: target) {
                    _ = try? call(
                        method: event.method,
                        descriptor: descriptor,
                        on: target,
                        arguments: [.object(text)]
                    )
                    break
                }
            }
        }
    }

    func notifyWebClient(_ view: NativeWebView, handle: UInt32, started: Bool) {
        guard view.client != 0, !view.url.isEmpty else { return }
        let method = started ? "onPageStarted" : "onPageFinished"
        let descriptor = "(Landroid/webkit/WebView;Ljava/lang/String;)V"
        if responds(to: method, descriptor: descriptor, on: view.client) {
            _ = try? call(
                method: method,
                descriptor: descriptor,
                on: view.client,
                arguments: [.object(handle), .object(stringHandle(view.url))]
            )
        }
    }

    /// Answers the JavaScript an extension checks a loaded page with: its
    /// HTML, its title and its cookies, as JSON.
    func webViewScript(_ view: NativeWebView, script: String) -> Any? {
        let lower = script.lowercased()
        if lower.contains("outerhtml") || lower.contains("documentelement.innerhtml") || lower.contains("document.body.innerhtml") {
            return view.html
        }
        if lower.contains("document.title") {
            return view.title
        }
        if lower.contains("document.cookie") {
            let host = URL(string: view.url)?.host ?? ""
            let header = URL(string: view.url).flatMap { WebCookieStore.shared.header(for: $0) } ?? ""
            return header.isEmpty ? "\(host)=" : header
        }
        if lower.contains("document.readystate") {
            return "complete"
        }
        return nil
    }
}
