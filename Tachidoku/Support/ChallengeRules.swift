//
//  ChallengeRules.swift
//  Tachidoku
//
//  What a site's browser check (Cloudflare, Anubis and the rest) looks like in a response,
//  which cookies mean it was passed, and which checks want a person's tap. Pure rules shared by
//  the interpreter's HTTP client, the hidden browser views and the tests, so every path agrees.
//

import Foundation

enum ChallengeRules {
    /// Titles challenge pages show while they verify the browser.
    static let challengeTitles: [String] = [
        "just a moment", "attention required", "checking your browser",
        "verify you are human", "verifying you are human", "please wait",
        "请稍候", "稍等", "confirmation", "making sure you're not a bot",
    ]

    /// Markup only a challenge page carries: Cloudflare's scripts and Anubis's proof of work.
    static let strongMarkers: [String] = [
        "/cdn-cgi/challenge-platform", "challenge-platform", "window._cf_chl_opt",
        "cf-browser-verification", "cf_chl_", "__cf_chl", "cf-chl",
        "/.within.website/", "anubis_challenge",
    ]

    /// Markers of a page that shows a captcha box a person has to tap.
    static let interactiveMarkers: [String] = [
        "cf-turnstile", "challenges.cloudflare.com", "h-captcha", "hcaptcha.com",
        "g-recaptcha", "recaptcha/api.js", "recaptcha.net",
    ]

    static func isChallengeTitle(_ title: String) -> Bool {
        let lower = title.lowercased()
        return challengeTitles.contains { lower.contains($0) }
    }

    /// The cookies a site sets once its check is passed: Cloudflare's and Anubis's.
    static func isClearanceCookie(name: String) -> Bool {
        let lower = name.lowercased()
        return lower == "cf_clearance" || lower.hasSuffix("anubis-auth")
    }

    /// Whether a cookie domain covers the host, with or without a leading dot.
    static func domainMatches(host: String, cookieDomain: String) -> Bool {
        let host = host.lowercased()
        let domain = cookieDomain.lowercased()
        let bare = domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
        return bare.isEmpty || host == bare || host.hasSuffix("." + bare)
    }

    static func isProofOfWork(body: String, path: String?) -> Bool {
        let lower = body.lowercased()
        if path?.hasPrefix("/.within.website/") == true, lower.contains("anubis") { return true }
        guard lower.contains("anubis") else { return false }
        return lower.contains("/.within.website/")
            || lower.contains("making sure you're not a bot")
            || lower.contains("anubis_challenge")
    }

    /// Whether an HTTP response is a check a browser can clear. Strong challenge markup counts
    /// on a 200 as well as on Cloudflare's error statuses; a plain page that merely mentions
    /// Cloudflare is not a challenge.
    static func isChallengeResponse(
        status: Int,
        body: String,
        cfMitigated: String?,
        server: String?,
        hasCfRay: Bool,
        urlPath: String?
    ) -> Bool {
        if cfMitigated?.lowercased() == "challenge" { return true }
        if isProofOfWork(body: body, path: urlPath) { return true }
        let lower = body.lowercased()
        let strong = strongMarkers.contains { lower.contains($0) }
        if status == 200 {
            return strong || lower.contains("<title>just a moment")
        }
        guard status == 403 || status == 429 || status == 503 else { return false }
        if strong || interactiveMarkers.contains(where: { lower.contains($0) }) { return true }
        if lower.contains("attention required") || lower.contains("enable javascript and cookies")
            || lower.contains("just a moment") || lower.contains("checking your browser") {
            return true
        }
        let srv = server?.lowercased() ?? ""
        return lower.contains("cloudflare") && (srv.contains("cloudflare") || hasCfRay)
    }

    /// Whether the page is a check that wants a person to tap a captcha box: hidden attempts
    /// hand it to the visible prompt instead of waiting out their timeout.
    static func isInteractiveChallenge(title: String, html: String) -> Bool {
        let lower = html.lowercased()
        guard interactiveMarkers.contains(where: { lower.contains($0) }) else { return false }
        return isChallengeTitle(title) || strongMarkers.contains { lower.contains($0) }
    }

    /// Whether a loaded page is the check itself, not the page behind it.
    static func isChallengePage(title: String, html: String) -> Bool {
        if isChallengeTitle(title) { return true }
        let lower = html.prefix(16384).lowercased()
        if strongMarkers.contains(where: { lower.contains($0) }) { return true }
        return interactiveMarkers.contains { lower.contains($0) }
            || lower.contains("verify you are human")
            || lower.contains("making sure you're not a bot")
    }
}
