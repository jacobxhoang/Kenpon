package eu.kanade.tachiyomi.network.interceptor

import okhttp3.Interceptor
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.Response
import java.io.IOException

// Replaces Suwayomi's CloudflareInterceptor, which hands challenges to a FlareSolverr server.
// Yomu has no server: a challenge fails the request with the page's URL, the app solves it in a
// WKWebView and passes the clearance cookies back (HostApi "setCookies"), then retries.
class CloudflareInterceptor(
    setUserAgent: (String) -> Unit,
) : Interceptor {
    init {
        userAgentSetter = setUserAgent
    }

    override fun intercept(chain: Interceptor.Chain): Response {
        val response = chain.proceed(chain.request())
        if (isChallenge(response)) {
            response.close()
            throw CloudflareChallengeException(chain.request().url.toString())
        }
        return response
    }

    companion object {
        /**
         * Changes the user agent of every request (NetworkHelper's). The app sets its web view's own,
         * since Cloudflare ties a clearance to the user agent that earned it.
         */
        @Volatile
        var userAgentSetter: ((String) -> Unit)? = null

        private val CHALLENGE_CODES = listOf(403, 429, 503)
        private val SERVER_CHECK = arrayOf("cloudflare-nginx", "cloudflare")

        /** Found only in Cloudflare's challenge pages: its challenge script and the page that loads it. */
        private val CHALLENGE_MARKERS = listOf(
            "/cdn-cgi/challenge-platform/",
            "window._cf_chl_opt",
            "cf-browser-verification",
            "cf_chl_",
            "<title>Just a moment...</title>",
        )

        private fun peek(response: Response): String =
            runCatching { response.peekBody(PEEK).string() }.getOrDefault("")

        /**
         * Anubis, a proof-of-work check some sites use instead of Cloudflare's: it returns its
         * page with a challenge script and cookies a web view earns. Some sites serve it at the
         * requested address rather than redirecting under `/.within.website/`.
         */
        private fun isProofOfWork(response: Response, page: String): Boolean {
            val lower = page.lowercase()
            if ("anubis" !in lower) return false
            return response.request.url.encodedPath.startsWith("/.within.website/")
                || "/.within.website/" in lower
                || "making sure you're not a bot" in lower
                || "anubis_challenge" in lower
        }

        /** Enough of the page to find a marker: challenge pages put them in their first few kilobytes. */
        private const val PEEK = 64L * 1024

        /**
         * Whether [response] is a check that a browser can pass. Cloudflare says so in `cf-mitigated`;
         * otherwise only its challenge page has the challenge script, on its error statuses or on
         * a 200 page. A Cloudflare 403 without one is the site refusing the request (a ban, a
         * missing header, a rate limit), which the extension sees as it is, since a web view can't
         * pass it.
         */
        fun isChallenge(response: Response): Boolean {
            if (response.header("cf-mitigated").equals("challenge", ignoreCase = true)) return true
            val contentType = response.header("Content-Type")?.lowercase()
            val html = contentType == null || "html" in contentType || "xml" in contentType
            val page = if (html) peek(response) else ""
            if (page.isNotEmpty() && isProofOfWork(response, page)) return true
            val lower = page.lowercase()
            val markers = CHALLENGE_MARKERS.any { it.lowercase() in lower }
            if (response.code == 200) {
                if (!markers && "<title>just a moment" !in lower) return false
                return markers || "<title>just a moment" in lower
            }
            if (response.code !in CHALLENGE_CODES) return false
            if (markers) return true
            if ("cf-turnstile" in lower || "h-captcha" in lower || "g-recaptcha" in lower) return true
            if ("attention required" in lower || "enable javascript and cookies" in lower) return true
            val server = response.header("Server")?.lowercase()
            return server in SERVER_CHECK && "cloudflare" in lower
        }
    }
}

/** [url] is the challenged page: the app opens it in a web view, then passes the cookies back. */
class CloudflareChallengeException(val url: String) :
    IOException("Browser check on ${url.toHttpUrlOrNull()?.host ?: url}. Open the site in the app's web view to pass it, then retry.")

