# Where Tachidoku stands against Mihon

Tachidoku follows Mihon's source model and reader conventions closely on iOS, with native
SwiftUI/UIKit defaults where a platform equivalent makes sense. This page lists what is
built, where it lives, and the deliberate gaps.

## Feature parity

### Library and organisation

| Mihon | Tachidoku | Where |
| --- | --- | --- |
| Library grid or list, sort and filter | Cover grid or compact list; sort by title, recently read or date added; filter all/unread/offline | `Views/LibraryView.swift` |
| Categories and multi-select | Category shelves, rename/delete, filing a title, multi-select remove or categorise | `Views/LibraryView.swift`, `Views/CategoriesView.swift` |
| Updates tab and automatic checks | Check library for new chapters, unread badge counts, per-title counts, auto-download for new chapters, update intervals/skip rules in settings | `Store/AppStore.swift`, `Views/LibraryView.swift` |
| Locked tabs | Face ID/passcode lock for Library and History tabs | `Views/RootView.swift` |
| Custom tabs and default tab | Reorder/enable tabs, toggle labels, choose the default tab | `Views/GeneralSettingsView.swift` |
| History | Newest first, grouped by day, page reached, delete/clear controls | `Views/HistoryView.swift` |
| Reading statistics | Daily reading time, today/week/all-time totals, Year in Reading recap | `Sources/ReadingTime.swift`, `Views/StatisticsView.swift`, `Views/YearRecapView.swift` |
| Backups | JSON export/restore plus scheduled automatic backups kept in the app | `Views/BackupView.swift`, `Store/AppStore.swift` |
| Migrate a title to another source | Match titles in another source, carry marks by chapter number | `Views/MigrateView.swift` |

### Reader and appearance

| Mihon | Tachidoku | Where |
| --- | --- | --- |
| Paged LTR/RTL, vertical, webtoon, continuous | All modes plus automatic selection; double-page spreads; wide pages kept alone | `Views/ReaderView.swift`, `Views/ReaderView+Feed.swift` |
| Zoom and page gestures | Pinch/pan zoom, double-tap zoom, page slider, chapter sheet | `Views/ReaderPageViews.swift`, `Views/ReaderChaptersSheet.swift` |
| Tap zones | Separate paged and webtoon layouts: Disabled, L Shaped, Right And Left, Edge, Kindle-ish; invert, page transition animation, show zones on start | `Views/TapZoneSettingsView.swift`, `Views/ReaderView.swift` |
| Reader settings | Default reading mode, double-tap animation speed, reading-mode and tap-zone hints, Wi-Fi-only look-ahead, fullscreen, rotation, background colour, keep screen on, page number, E-Ink flash, skip read/filtered/duplicate chapters, chapter transition, paged and long-strip scale/crop/wide-page/zoom options, side padding, scroll-hide sensitivity | `Models/AidokuSettings.swift`, `Views/AidokuSettingsView.swift`, `Views/ReaderPageViews.swift`, `Support/ReaderImageEdits.swift` |
| Reader appearance | Background colour, brightness, orientation, keep screen on, page numbers, incognito mode, auto-scroll and preload/upscale settings; first-chapter loading transition page; preloads the next and previous chapters near the ends | `Views/ReaderView.swift`, `Views/ReaderView+Feed.swift`, `Views/AidokuSettingsView.swift` |
| Downloads and reading lists | Download new chapters globally, per-title auto-download, excluded categories, delete after reading/manual mark-as-read, keep bookmarked downloads, auto-download ahead while reading, parallel downloads, remove read chapters | `Models/AidokuSettings.swift`, `Views/AidokuSettingsView.swift`, `Views/DownloadsView.swift`, `Store/AppStore.swift` |
| Chapter bookmarks | Bookmark/unbookmark chapters from the title chapter menu, reader menu and reader chapter sheet; bookmark badges in chapter lists, reader sheet and Downloads; kept through state, backups and source removal; respected by delete-after-reading unless allowed | `Store/AppStore.swift`, `Views/MangaDetailView.swift`, `Views/ReaderChaptersSheet.swift`, `Views/ReaderView.swift`, `Views/DownloadsView.swift` |
| Themes | All 15 current Mihon `AppTheme` palettes, System/Light/Dark, Pure black dark mode, native translucent bars, themed cards/rows | `Models/AppThemes.swift`, `Views/AidokuSettingsView.swift` |
| Library layout | Standard, Compact and Custom row layouts with preview diagrams | `Views/AidokuSettingsView.swift`, `Views/LibraryView.swift` |
| Date/time display | Date format and time format choices, relative “Today/Yesterday” timestamps, render images in descriptions | `Models/DisplayFormats.swift`, `Views/AidokuSettingsView.swift`, `Views/MangaDetailView.swift` |
| Source settings and filters | Extension preference screens and source filter sheets | `Views/SourcePreferencesView.swift`, `Views/FilterSheet.swift` |
| Dictionary lookup | Yomitan dictionary import, lookup screen, saved vocabulary, Live Text on pages | `Sources/DictionaryStore.swift`, `Views/DictionaryView.swift`, `Views/LiveTextPageImage.swift` |

### Sources and extensions

| Mihon | Tachidoku | Where |
| --- | --- | --- |
| Extension repositories and installs | Built-in Keiyoushi catalogue, suggested manga/Aniyomi repositories, add any JSON/min/pb index, signature checks, update one/all, remove | `Views/ExtensionsView.swift`, `Views/RepositoryView.swift`, `Sources/ExtensionRepository.swift` |
| Extension runtime | Extensions' own Kotlin on the embedded JVM host; interpreter fallback; JavaScriptCore script sources | `Sources/YomuRuntimeSource.swift`, `Sources/RuntimeSource.swift`, `ExtensionRuntime/`, `ExtensionHost/` |
| Sources: popular/latest/search/filters | All, including multi-language sub-sources and paging | `Views/BrowseView.swift`, `Views/SubSourceBrowserView.swift`, `Views/SearchViews.swift` |
| Global search and history | Search all sources at once grouped by source, recent searches, tag search | `Views/SearchViews.swift` |
| Local files, servers, JS sources | CBZ imports, Komga media servers, `.js` sources added from Files | `Sources/LocalLibrarySource.swift`, `Sources/KomgaSource.swift`, `Sources/ScriptedSource.swift` |
| Cloudflare/bot-check handling | WebView solver, interactive prompt, in-app browser with shared cookies | `ExtensionRuntime/Cloudflare*.swift`, `Sources/WebChallenge.swift`, `Views/MangaDetailComponents.swift` |

### Anime and tracking

| Mihon | Tachidoku | Where |
| --- | --- | --- |
| Aniyomi anime extensions | Catalogues, filters, seasons, episodes, hosters, lazy streams and local proxy streams | `Sources/YomuRuntimeSource.swift`, `ExtensionHost/` |
| Video player | AVPlayer with server/quality/subtitle menus, playback speed, AirPlay, seek controls | `Views/AnimePlayerView.swift` |
| Subtitles | Parsed subtitle tracks displayed over the player | `Models/Subtitles.swift`, `Views/AnimePlayerView.swift` |
| Trackers | MyAnimeList and AniList sign-in, search/link, score/progress display, progress updates | `Store/TrackerStore.swift`, `Views/TrackerLinkView.swift` |

## Deliberate gaps and current limits

- **Other trackers**: Kitsu, Shikimori and Bangumi are not built; MyAnimeList and AniList
  need their own OAuth apps and API keys entered in the app.
- **Background scheduling**: iOS does not run the app on a timer. Scheduled backups and
  library update checks run when the app opens, returns to the foreground or the user asks.
- **Anime offline downloads**: episodes stream in the player; offline downloads are built for
  manga chapters, not video.
- **Novel text reader**: novel-style JS/TS modules can be listed and parsed, and text reader
  settings exist in the settings model, but there is no dedicated long-form text reader UI
  comparable to Mihon's.
- **Mihon backup files**: Tachidoku exports and restores its own JSON backup format; importing
  Mihon's `.tachibk`/`.proto.gz` backup is not implemented.
- **Settings compatibility fields**: some Aidoku/Mihon setting options are persisted for
  compatibility or future work without a visible control; the Settings screens only show
  options that are wired to behaviour.
- **Site-side failures**: geo-IP blocks need a matching network, login-only sources need an
  in-app browser sign-in, and changed site HTML needs an updated extension from its
  repository.

## Verification

- Unit tests run on every push: `TachidokuTests/TachidokuTests.swift` covers models, update
  rules, old state decoding, filters, tracker parsing, subtitles, repository indexes,
  jsoup selectors, statistics, page cache and backups.
- Host jobs run smoke and broad sweeps against live extensions; the optional full sweep runs
  every extension across all offered repositories. See
  [EXTENSION-RUNTIME.md](EXTENSION-RUNTIME.md).
- Simulator builds exercise the interpreter; host-only runtime paths need a device IPA build.
- Visual and interaction changes should be checked on a simulator in light and dark themes
  and with Dynamic Type/VoiceOver; see [DESIGN.md](DESIGN.md).
