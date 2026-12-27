# Extension runtime

Tachidoku runs Mihon, Tachiyomi and Aniyomi extensions without a server. It has two
execution engines on device and a third JavaScript engine for script sources:

1. **Embedded JVM host** — a release IPA embeds OpenJDK's iOS port and a Kotlin host that
   loads each extension's own bytecode.
2. **Dalvik interpreter** — the in-app bytecode interpreter used by simulator builds and as a
   first attempt beside host sources.
3. **JavaScript/TypeScript module runtime** — JavaScriptCore with the same host methods,
   plus user-added `.js` sources.

[ARCHITECTURE.md](ARCHITECTURE.md) covers how sources plug into the app;
[PERFORMANCE.md](PERFORMANCE.md) lists the speed rules.

## Embedded JVM host

- **JVM**: OpenJDK's iOS port — the Zero interpreter, since iOS forbids generated machine
  code — built as static libraries (`libjvm.a`, JDK natives, `libffi.a`) and linked with
  `-force_load` and `-Wl,-export_dynamic`.
- **Extension host** (`ExtensionHost/`, a Kotlin/JVM Gradle project in this repository):
  verifies package signatures, converts APKs with dex2jar (or uses a repository's prebuilt
  JAR), loads each extension in its own class loader with Suwayomi-Server's AndroidCompat
  stand-ins, and exposes one JSON entry point: `HostApi.call(method, paramsJson) ->
  resultJson`.
- **App side** (`Tachidoku/ExtensionRuntime/`): everything the host needs from the device —
  HTTP/TLS, cookies, web views, Cloudflare checks, images, preferences, local HTTP proxy —
  is answered in Swift. The sides meet through `YomuJVM.c/.h` (VM start, calls) and
  `YomuHostServices.c/.h` (Android native shims). `HostTls.swift` uses Network.framework for
  the TLS handshake; `HostWebViews.swift` runs WKWebView instances in the app window;
  `HostPageScripts.swift` injects page scripts; `YomuAppShims.swift` bridges app services.
- **Runtime packaging**: the workflow packs the runtime into `Runtime/java-home.aar` (an
  Apple Archive unpacked to `Application Support/Runtime/` on first launch) and
  `Runtime/app/*.jar`. `JavaHome.swift` caches the unpacked runtime per build.

### Host call surface

The host exposes the operations `YomuRuntimeSource` needs:

- `installed`, `warm`, `sources`, and source discovery.
- Catalogue lists, search, filters, source preferences, sub-sources.
- Combined title updates (`titleUpdate`): details plus chapters/episodes/seasons in one call,
  with suspend callbacks when extensions use them, serialized per package where a source
  requires it.
- Page and image downloads, with the destination file passed in so images are written once.
- Anime hosters, lazy stream resolution and subtitle/video metadata; local HTTP proxy
  contents are rewritten for playback.
- Extension installs and uninstalls; install requests carry the repository's APK/JAR addresses
  and signing key so the host does not re-read the whole repository index.
- Cookie and WebView messages used by Cloudflare-aware extensions.

### Host caching and concurrency

- The app persists `host-cache.json` with the last installed extensions and sources and reads
  it before the host answers, so launch never waits for the VM.
- Packages whose installed build has not changed keep cached source descriptors; the host
  class-loads an extension's classes only when one of its sources is first used.
- `ExtensionRuntime` keeps a small worker pool with large stacks and dedicated priority
  threads for user-facing calls. Calls to the host are serialized per package where extension
  code requires it.
- Cookies live in `WebCookieStore` (persisted at `Cookies/web.json`), are attached to OkHttp
  requests and redirects, and are shared with WKWebView via `WKWebsiteDataStore.default()`.
  Cloudflare checks clear stale clearance cookies before solving and can run an in-page
  `fetch` in the solved WebView for sites that reject URLSession's TLS fingerprint.
- The in-app browser (`SafariView`) and Cloudflare prompts import WKWebView cookies back to
  the store and to the host, so a sign-in made once reaches extensions.

## Dalvik interpreter

`Tachidoku/Support/` contains the in-app interpreter (`Interpreter.swift`, `Dalvik.swift`,
`DexFile.swift`) and stand-ins for the Android and JVM libraries extensions use. It runs
imported APKs directly on device or in the simulator, which has no embedded JVM.

- **Coverage**: Android surface (Context, Uri, Settings, SharedPreferences, Bitmap, WebView
  shims), OkHttp/Okio, jsoup selectors, kotlinx.serialization, RxJava 2/3, kotlin stdlib and
  coroutines, java.time/java.util/collections, crypto/big integer and reflection helpers.
  Stand-ins are split by area into `StandIns*.swift` files.
- **Execution** (`RuntimeSource.swift`): packages are read once, each source gets a machine
  and thread-safe session, and calls run on worker threads with a larger stack. Transient
  HTTP failures are retried once; busy responses wait before retrying.
- **Discovery**: `RuntimeSource.discoverSources` asks an extension factory what sources it
  builds and caches descriptors in `extension-sources.json`.
- **FallbackSource**: when the host also has the package, the app runs the interpreter source
  and hands uncaptured operations to the host source.
- **Limits**: it is best-effort; an extension that needs unsupported bytecode or libraries
  fails with a reported error, and the app surfaces it instead of crashing.

## JavaScript and TypeScript sources

- `ModuleRuntime.swift` and `ModuleRuntime.js.txt` run JS/TS extensions (including Aniyomi
  and novel-style modules) in JavaScriptCore, mapping their calls onto the same host method
  surface and keeping a module workspace under `Application Support/Modules/`.
- `ScriptedSource.swift` loads user `.js` files from `Application Support/Scripts/` with
  `ScriptPrelude.swift` providing the source API (popular/latest/search/details/chapters/
  pages). Script errors are collected and shown in Settings.

## Repositories and installations

- **Built-in catalogue**: Keiyoushi's `keiyoushi-index.pb` ships in
  `Tachidoku/Resources/`; `ExtensionRepositories` parses it once in the background. The
  default repository address is Keiyoushi's `index.pb`.
- **Repository formats**: JSON arrays, wrapped Keiyoushi JSON (`extensionList.extensions`),
  and protobuf catalogues (`index.pb`, gzipped or plain) are supported. Each parse returns
  entries, the repository name and signing key from one pass. Codeberg Git LFS pointers are
  rewritten to media URLs.
- **Suggested repositories**: Cursed Yūzōnō for manga plus the Aniyomi repositories from the
  EverythingMoe guide (Yūzōnō, salmanbappi, Secozzi, hollow FR, Claudemirovsky) are offered by
  name in Extensions.
- **Installation**: repository entries install through the host on device builds (signature
  checked by the host) while a simultaneous download stores the package for the interpreter.
  Local imports from Files install into the interpreter store and appear in Extensions.
  Updates run per extension or all at once; installed lists and repository loads are
  deduplicated by package/repository id.
- **Icons and size**: repository icons are decoded once into the image cache; installed
  package icons and sizes are read off the main thread.

## Build pipeline

`.github/workflows/extension-runtime.yml` is the entry point.

| Job | Runs | What it does |
| --- | --- | --- |
| `tests` | Every push to `main` and every workflow dispatch | Builds the app and runs `TachidokuTests` on a simulator; uploads test output on failure |
| `jvm` | Workflow dispatch or commits containing `[ipa]` | Builds OpenJDK's static runtime for device targets on macOS, cached between runs |
| `host` | Dispatch, pushes and PRs | Checks out Suwayomi-Server, applies the vendor network patch, builds the host JARs with Gradle, runs the smoke test and broad sweep |
| `ipa` | Dispatch or `[ipa]` | Links the static JVM libraries, packs `Runtime/java-home.aar` and host JARs, runs `.github/ios/build-ipa.sh` and uploads `Tachidoku-unsigned.ipa` |
| `full-sweep` | Dispatch with the sweep box or commits containing `[sweep]` | Sharded sweep over every extension across the offered repositories and languages |

Device IPA steps:

1. Push the repository to GitHub.
2. Run **Actions → Extension runtime → Run workflow** (optionally tick the sweep box).
3. Download the `Tachidoku-unsigned.ipa` artifact from the completed run.
4. Sign and install with your preferred method (TrollStore or your own signer).

The workflow also runs the unit tests; the app targets iOS 26, so the runner selects a
matching Xcode and simulator. Simulator **Run** builds intentionally omit the JVM runtime and
use the interpreter.

## Tests and sweeps

- **Unit tests** (`TachidokuTests/TachidokuTests.swift`): model merging, update rules, settings
  and library decoding, source filters, interpreter self-test, chapter numbers, tracker
  parsing, subtitles, page cache, anime DTOs, JSON/protobuf repository parsing, jsoup
  selectors, statistics, language filters and backups. The interpreter self-test runs inside
  the test suite.
- **Smoke test** (`Sweep` in `yomu.host`): a small sample of live Keiyoushi manga and Aniyomi
  anime extensions goes through install, warm-up, sources, filters, lists, combined title
  update, pages or stream lists and first page/video. Live sites can fail without failing the
  build; failures are annotations and log artifacts.
- **Broad sweep**: per-repository English sample (up to 35) reports pass counts and grouped
  failure causes in one notice.
- **Full sweep**: every extension in every offered repository/language across sharded jobs
  with `shard=i/n`, writing JSONL results and summary tables as artifacts.

## Known limitations and troubleshooting

- **Simulator vs device**: the simulator build has no JVM host; extensions run through the
  interpreter. Device behaviour of host-only features (Cloudflare, proxied anime streams,
  some library classes) must be checked on a signed IPA build.
- **Cloudflare and bot checks**: automated clearance works for many sites. Interactive
  challenges show a WebView prompt; passing it shares its cookies with the source. If a site
  still refuses, the extension may need an updated version or the app needs a fresh sign-in
  in the in-app browser.
- **Geo-restricted sites**: sources blocked by IP region still need a matching network/VPN.
- **Login and source settings**: sources that require accounts need the user to sign in via
  the in-app browser or configure them in Source settings.
- **Outdated selectors**: when a site changes its HTML, update the extension from its
  repository; the app does not patch extension code.
- **Interpreter gaps**: unsupported bytecode or libraries show as source errors. New
  stand-in coverage belongs in the appropriate `Support/StandIns*.swift` file and the jvm/host
  build paths.
- **Memory**: the interpreter shares a bounded machine cache; large chapters rely on
  streaming/page caches rather than keeping every decoded page.

## Runtime file map

| Path | Purpose |
| --- | --- |
| `Tachidoku/ExtensionRuntime/ExtensionRuntime.swift` | Host job queues, boot, JSON calls, ready gate |
| `Tachidoku/ExtensionRuntime/YomuJVM.c/.h`, `YomuHostServices.c/.h`, `YomuImageServices.c` | JNI bridge and native shims |
| `Tachidoku/ExtensionRuntime/HostTls.swift` | Network.framework TLS for the host |
| `Tachidoku/ExtensionRuntime/HostWebViews.swift` | WKWebView host bridge |
| `Tachidoku/ExtensionRuntime/CloudflareSolver.swift`, `CloudflarePrompt.swift` | Bot-check solving and interactive prompt |
| `Tachidoku/ExtensionRuntime/ModuleRuntime.swift/.js.txt` | JavaScriptCore module runtime |
| `Tachidoku/ExtensionRuntime/JavaHome.swift`, `YomuAppShims.swift`, `ExtensionFailure.swift` | Runtime unpacking, app shims and error mapping |
| `Tachidoku/Sources/RuntimeSource.swift`, `FallbackSource.swift`, `YomuRuntimeSource.swift` | Source implementations for the two engines |
| `Tachidoku/Sources/ExtensionStore.swift`, `ExtensionRepository.swift`, `ExtensionPackage.swift` | Package store, repositories and package metadata |
| `Tachidoku/Support/StandIns*.swift`, `Interpreter.swift`, `Dalvik.swift`, `DexFile.swift` | Dalvik interpreter and stand-ins |
| `ExtensionHost/` | Kotlin host, AndroidCompat shims and `HostApi` |
| `ExtensionHost/host/src/main/kotlin/yomu/host/` | Host implementation, registry, sweep tool and DTOs |
