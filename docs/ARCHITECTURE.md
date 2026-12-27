# Architecture

Tachidoku is a native SwiftUI app for iOS 26 with one job: turn Mihon, Tachiyomi and
Aniyomi extension sources into a fast manga reader and anime player without a server.
This document maps how the pieces fit, where data lives and where to change things.

## Layers at a glance

```mermaid
flowchart TD
    UI["SwiftUI views · Views/"] --> Store["AppStore · Store/"]
    Store --> Sources["MangaSource · Sources/"]
    Sources --> Host["YomuRuntimeSource · embedded JVM host"]
    Sources --> Interp["RuntimeSource · Dalvik interpreter"]
    Sources --> Scripts["ScriptedSource · JavaScriptCore"]
    Sources --> BuiltIn["KomgaSource · LocalLibrarySource"]
    Store --> Disk["Application Support/Tachidoku · JSON, downloads, caches"]
    Host --> Site["External sites & repositories"]
    Interp --> Site
    Scripts --> Site
    BuiltIn --> Site
```

- **Views** (`Tachidoku/Views/`) render the library, browse, reader, player and every
  settings page. They read state through the `Observable` `AppStore` and never own persisted
  data.
- **AppStore** (`Store/AppStore.swift`) owns the library, progress, history, settings,
  categories, trackers, downloads, extension state and backup/restore. It loads state off the
  main thread, saves it asynchronously and builds the source lookup used by the UI.
- **Sources** (`Sources/`) all conform to `MangaSource` (`Models/MangaSource.swift`), which
  covers catalogue listings, search and filters, title details, chapters or episodes, pages,
  anime seasons/hosters/streams, source preferences, sub-sources and optional website links.
- **Executors** run extension code: the embedded JVM host on device builds, the in-app Dalvik
  interpreter as the simulator/fallback runtime, and JavaScriptCore for script sources.
  [EXTENSION-RUNTIME.md](EXTENSION-RUNTIME.md) goes deeper.

## App shell and navigation

- `TachidokuApp.swift` creates the shared `AppStore` and presents `RootView`.
- `RootView` hosts the customizable tab bar (`AppTab`: Library, Updates, Browse, History,
  Downloads, Settings). Tab order and labels come from settings; the selected tab and the
  default-tab preference are persisted. Library and History can require Face ID or the
  device passcode before they show.
- `RootView` also applies the active appearance: the chosen Mihon theme palette through
  `\.appTheme`, the forced or system color scheme, the root tint, the themed screen backdrop
  and `ThemeChrome` for UIKit-backed bar tints.
- `MoreView` is the Settings hub: General, Appearance, Library, Reader, Tracking,
  Extensions, Extension Runtime, Media Servers, Backups, Downloads, Advanced, About and
  Statistics.
- `ReaderView` opens in a full-screen cover; anime episodes open in `AnimePlayerView`.
  Title pages push onto each tab's `NavigationStack`.

## State, persistence and privacy

Everything lives in the app container. There is no account, backend or sync service.
`Application Support/Tachidoku/` holds:

| Path | Contents |
| --- | --- |
| `state.json` | Library, progress, read marks, settings, history, categories, recent searches, update state, tracker links, last backups, selected tab |
| `host-cache.json` | Last installed extensions and sources reported by the embedded host |
| `extension-sources.json` | Discovered source descriptors for interpreter packages |
| `Extensions/` | Imported APKs/JARs, icons, `extensions.json`, `repositories.json`, remembered icon URLs |
| `Downloads/` | Offline chapter pages and `downloads.json` |
| `ReadingTime/` | Daily reading seconds (`reading-time.json`) |
| `Chapters/` | Cached title details and chapter lists |
| `LocalFiles/` | Imported CBZ archives and their page images |
| `Dictionaries/` | Imported Yomitan dictionaries and saved vocabulary |
| `Scripts/` | User-added JavaScript sources |
| `Backups/` | Automatic backups kept in the app |
| `Cookies/web.json` | Persistent extension cookie jar shared with in-app web views |
| `ExtensionHost/`, `Runtime/`, `Modules/` | Host data, unpacked Java runtime, JavaScript module workspace |
| `ExtensionPreferences/` | Source preference values for extensions |

The downloaded-page/cover image cache (`RemoteImages`) lives in the system Caches directory;
compiled upscale models live under `Application Support/UpscaleModels/`. Tracker OAuth tokens
and API keys live in the Keychain (`TrackerStore`, `ApiKeyManager`).

- **Saving** (`AppStore.save`): coalesced on a background queue, newest state wins, with
  `flush()` called when the app backgrounds. Reading time, downloads and chapter cache write
  off the main thread too.
- **Backups**: manual export/restore uses one JSON file with the library, progress, read
  marks, settings, history, categories and tracker links. Scheduled automatic backups run when
  the app opens or returns to the foreground, since iOS does not run the app on a timer.
- **Privacy**: extension cookies, credentials entered in media servers and extension settings
  stay in the container; only tracker tokens and API keys use the Keychain.

## Source implementations

| Implementation | Role |
| --- | --- |
| `YomuRuntimeSource` | Host-installed extensions running on the embedded JVM. Manga and anime sources, combined title updates, pages and streams |
| `RuntimeSource` | Dalvik bytecode interpreter for imported APKs; used in simulator builds and as the first attempt beside a combined source |
| `FallbackSource` | Pairs an interpreter source with a host source, letting the host take over calls the interpreter cannot finish |
| `ScriptedSource` | `.js` sources added from Files, executed in JavaScriptCore |
| `KomgaSource` | A Komga media server added in Settings → Media Servers |
| `LocalLibrarySource` | CBZ archives imported from Files |

`ExtensionStore` manages imported packages and icons; `ExtensionRepositories` reads
Keiyoushi's bundled `keiyoushi-index.pb`, suggested Aniyomi repositories and user-added
repositories. `AppStore.sourceSummaries` and `AppStore.source(id:)` cache the source lists and
lookups until extensions or repositories change.

## Title and chapter flow

1. Browse or search creates `Manga` records from a source listing.
2. `MangaDetailView` asks `source.titleUpdate(for:)` — a combined details + chapter/episode
   call when the extension supports it, otherwise separate calls applied as each arrives. The
   last result is kept in `ChapterCache` and shown immediately on the next open.
3. Opening a chapter loads `[PageRef]` from the source (remote URL, authenticated URL, hosted
   file or local file), from the download store when offline, or from the session page cache.
4. `ReaderView` renders paged spreads or the webtoon scroll, preloads ahead, records progress,
   history and reading time (unless incognito) and caches pages.
5. Anime titles resolve hosters and video streams lazily, then play in `AnimePlayerView`.

## Reader and playback

- **Modes**: paged LTR, paged RTL, vertical paged, webtoon and continuous scroll, plus
  automatic mode selection from settings and source language. Double-page spreads keep wide
  pages alone; pinch/pan zoom and double-tap zoom live in `ReaderPageViews`.
- **Reading controls**: background colour/brightness, fullscreen, keep screen on, page
  numbers, rotation, double-tap animation speed, reading-mode and tap-zone hints on first
  open, E-Ink flash, skip read/filtered/duplicate chapters, chapter transition pages, Wi-Fi-only
  look-ahead, orientation, chapter sheet with sorting/filtering, auto-scroll in webtoon mode
  and continuous next-chapter scroll. Paged options cover scale type, zoom start position,
  crop borders, auto-zoom/pan for wide images, splitting and rotating wide pages. Long-strip
  options cover side padding, scroll-hide sensitivity, crop, split/rotate, double-tap zoom and
  zoom-out control (`ReaderPageViews`, `Support/ReaderImageEdits.swift`).
- **Tap zones**: the Tap zones screen (`TapZoneSettingsView`) provides separate paged/webtoon
  layouts, inversion, page transition animation and a first-open zone hint.
- **Chapter bookmarks**: `AppStore.bookmarkedChapters` stores chapter ids; bookmark toggles
  live in the title chapter menu, reader menu and reader chapter sheet, with badges in
  chapter lists, the reader sheet and Downloads. Bookmarks travel in state and backups, are
  pruned with their source/title, and can protect downloads from automatic deletion.
- **Live Text and dictionaries**: `LiveTextPageImage` enables system Live Text selection on
  pages when dictionary lookup is enabled. Settings → Dictionaries imports Yomitan archives,
  offers manual lookup and stores a vocabulary list.
- **Downloads**: `DownloadStore` queues chapters, downloads in parallel, writes pages straight
  from hosted sources when possible and lists saved chapters offline. Downloads settings
  apply delete-after-reading/manual mark-as-read, bookmarked-download protection, excluded
  auto-download categories, global new-chapter auto-download and download-ahead while reading.
- **Anime player**: `AnimePlayerView` uses `AVPlayer` with server, quality, subtitle and
  playback speed menus, AirPlay output, seek gestures and episode progress/history. Subtitle
  files are parsed by `Models/Subtitles.swift`.

## Appearance and display

`Models/AppThemes.swift` holds the 15 Mihon `AppTheme` color schemes and the
`AppThemePalette` environment. `ThemeChrome` tints UIKit bars without replacing their
translucent backgrounds. Screens use `themedScreenBackground()` and list rows use
`themedListRow()` so every surface follows the palette. `Models/DisplayFormats.swift`
centralizes date, time, relative timestamp and example formatting. See
[DESIGN.md](DESIGN.md) for the layout, theming and accessibility rules.

## Tests and verification

- `TachidokuTests/TachidokuTests.swift` uses Swift Testing (`@Test`) for model merging,
  update rules, old settings/library decoding, source filters, the interpreter self-test,
  chapter numbers, tracker parsing, subtitles, page cache, anime DTOs, repository index
  parsing (JSON and protobuf), jsoup selectors, statistics, language filters and backups.
- The **Extension runtime** workflow runs the unit tests on every push, plus optional host
  smoke, broad and full sweeps. See [EXTENSION-RUNTIME.md](EXTENSION-RUNTIME.md) and
  [PERFORMANCE.md](PERFORMANCE.md).

## Where to make changes

| Task | Start here |
| --- | --- |
| New screen or settings control | `Views/`, `Models/AidokuSettings.swift` (keep new fields optional for old state files) |
| Library state or backup | `Store/AppStore.swift` |
| Source behaviour | `Models/MangaSource.swift`, `Sources/RuntimeSource.swift`, `Sources/YomuRuntimeSource.swift`, `ExtensionHost/` |
| Reader gestures or modes | `Views/ReaderView.swift`, `Views/ReaderView+Feed.swift`, `Views/ReaderPageViews.swift`, `Views/TapZoneSettingsView.swift` |
| Appearance/themes | `Models/AppThemes.swift`, `Models/DisplayFormats.swift`, `Views/AidokuSettingsView.swift` |
| Extension host API | `ExtensionHost/host/src/main/kotlin/yomu/host/` and `Tachidoku/Sources/YomuRuntimeSource.swift` |
| Performance | [PERFORMANCE.md](PERFORMANCE.md) |
