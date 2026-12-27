<div align="center">

<img src="Tachidoku/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="144" alt="Tachidoku app icon">

# Tachidoku

**Manga, read your way.**

A native SwiftUI manga reader and anime player for iPhone and iPad that runs Mihon, Tachiyomi
and Aniyomi extensions on device — no server required.

![Platform](https://img.shields.io/badge/platform-iOS%2026-1d1d1f?style=for-the-badge&logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5-F05138?style=for-the-badge&logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-native-5C52CC?style=for-the-badge&logo=swift&logoColor=white)
![Extensions](https://img.shields.io/badge/Mihon%20extensions-on%20device-2ea44f?style=for-the-badge)

[Features](#features) · [How it works](#how-it-works) · [Getting started](#getting-started) · [Project layout](#project-layout) · [Documentation](#documentation)

</div>

---

## Overview

Tachidoku turns Mihon/Tachiyomi manga extensions and Aniyomi anime extensions into a native
iOS experience. Extension repositories, installed packages, library state, downloads, caches
and account tokens all stay on the device; there is no backend, no account and no third-party
Swift package dependency.

It focuses on:

- A fast, comfortable **library and reader** with paged, webtoon and continuous modes.
- **Mihon's appearance system**: all 15 Mihon themes, pure black dark mode, native
  translucent bars and themed surfaces throughout.
- **On-device extension execution**: an embedded JVM host on device builds, a Dalvik
  interpreter for simulator builds and fallback, and JavaScriptCore for script sources.
- **Aniyomi support**: anime catalogues, seasons, episodes, hosters, subtitles and an
  AVPlayer-based player.

## Features

### Library and updates

- Cover grid, compact list or custom row layout with sort, filter and category shelves.
- Multi-select actions, pinning rules, unread/downloaded badges and category filing.
- Library update checks with per-title new-chapter counts, badges and optional
  auto-download of new chapters.
- Face ID or passcode locks for the Library and History tabs.
- Customizable tabs, tab labels and default tab.

### Reader and appearance

- Paged LTR, paged RTL, vertical paged, webtoon and continuous scroll modes; automatic mode
  selection; double-page spreads with wide pages kept alone.
- Pinch/pan zoom, double-tap zoom, page slider, chapter sheet, continuous next-chapter
  scroll, auto-scroll and preloading, with pages preloaded from the next and previous chapters.
- **Reader settings**: default reading mode, double-tap animation speed, reading-mode and
  tap-zone hints, Wi-Fi-only look-ahead, fullscreen, rotation, background colour, keep screen
  on, page number, E-Ink flash, skip read/filtered/duplicate chapters, chapter transition, and
  paged/long-strip scale, crop, wide-page, side padding, zoom and scroll-hide options.
- **Tap zones** screen with separate Paged and Webtoon layouts — Disabled, L Shaped, Right
  And Left, Edge and Kindle-ish — plus invert tap zones, animate page transitions and show
  tap zones on start.
- Reader background colour, brightness, orientation, keep screen on, page numbers and
  incognito mode.
- **Themes**: Default, Dynamic, Catppuccin, Green Apple, Lavender, Midnight Dusk, Nord,
  Strawberry Daiquiri, Tako, Teal & Turquoise, Tidal Wave, Yin & Yang, Yotsuba, Tokyo Night
  and Monochrome, in System/Light/Dark with optional Pure black dark mode.
- Display preferences: date and time formats, relative timestamps and rendering images from
  manga descriptions.
- Live Text on pages plus Yomitan-compatible dictionary import, lookup and saved vocabulary.

### Sources and extensions

- Built-in Keiyoushi catalogue and one-tap suggested repositories (Cursed Yūzōnō and the
  Aniyomi repositories from the EverythingMoe guide); add any repository by its JSON or
  protobuf index address.
- Install, update (one or all) and remove extensions with signature checks, repository icons
  and language tags.
- On-device execution with the embedded JVM host, Dalvik interpreter fallback, and
  JavaScript/TypeScript sources via JavaScriptCore.
- Browse and search catalogues with a source's own filters, multi-language sub-sources,
  global search grouped by source, recent searches and tag search.
- Komga media servers, CBZ archives imported from Files, and `.js` sources added from Files.
- Cloudflare and bot-check handling through a WKWebView solver, interactive prompt and
  in-app browser with shared cookies.

### Anime and tracking

- Aniyomi catalogues, seasons and episodes, server and quality selection, lazy stream
  resolution and local proxy playback.
- AVPlayer player with subtitle tracks, playback speed, AirPlay, seek controls and progress
  tracking.
- MyAnimeList and AniList sign-in, title search/linking, score and progress display, and
  progress updates while reading or watching.

### Offline, search, history and data

- Chapter downloads with queued/downloading/downloaded/failed states, retry, storage sizes and
  offline reading; auto-download new chapters globally or per title with excluded categories.
- Download management: auto-delete after reading or manual mark-as-read, delete-after-reading
  depth, keep bookmarked downloads, auto-download ahead while reading, and remove read chapters.
- Chapter bookmarks from the title chapter menu, reader menu and reader chapter sheet, with
  badges in chapter lists, the reader sheet and Downloads; bookmarks are saved in state and
  backups and protect downloads from automatic deletion.
- History grouped by day with page reached, clear/delete actions and search.
- Daily reading time, statistics and a Year in Reading recap.
- Manual JSON backup/restore plus scheduled automatic backups kept in the app.
- Event logs and diagnostics sharing from Settings → Advanced.

## How it works

Tachidoku speaks the source model Mihon and Aniyomi extensions use. A source lists popular
and latest titles, searches with filters, loads details and chapter or episode lists, and
resolves page images or video streams. Four execution paths share that model:

```mermaid
flowchart LR
    UI["SwiftUI views"] --> Store["AppStore"]
    Store --> Sources["MangaSource"]
    Sources --> JVM["Extension host · embedded JVM"]
    Sources --> Interp["Dalvik interpreter"]
    Sources --> JS["JavaScriptCore"]
    Sources --> BuiltIn["Komga · local CBZ"]
    Sources --> Repos["Repositories · network"]
    JVM --> Sites["Sites & repositories"]
    Interp --> Sites
    JS --> Sites
    BuiltIn --> Sites
    Store --> Disk["Library · downloads · caches"]
```

- **Extension host** — device builds embed OpenJDK's iOS port and the Kotlin host in
  `ExtensionHost/`, so Mihon and Aniyomi extensions run their own code on device with
  Android compatibility stand-ins, shared cookies, TLS, WKWebView, Cloudflare handling and
  JNI bridges. Details and chapter/episode/season lists use the extension's combined update
  call.
- **Dalvik interpreter** — simulator builds and fallback paths run extension bytecode in the
  app's own interpreter with stand-ins for RxJava, OkHttp, jsoup, kotlinx.serialization, the
  Kotlin standard library and the Android surface.
- **JavaScript sources** — `.js` sources added from Files run in JavaScriptCore against the
  same source interface, and JS/TS extension modules use the same host method surface.
- **Fast where it counts** — the host boots beside the first frame, state and lists load off
  the main thread, covers and pages are decoded to display size, and chapter/page caches keep
  navigation responsive. See [PERFORMANCE.md](docs/PERFORMANCE.md).

## Getting started

### Requirements

- iOS 26 SDK and Xcode 26 or newer for local builds.
- No third-party Swift package dependencies; the Xcode project is `Tachidoku.xcodeproj`
  with scheme `Tachidoku`.
- The embedded JVM is built in CI by the **Extension runtime** workflow; simulator builds
  run extensions through the interpreter.

### Run in the app

Tap **Run** in FreeMilk to build and open the simulator app. Simulator builds can install
extensions from repositories and local packages using the interpreter runtime.

### Build the device IPA

The embedded JVM and host JARs are built and packaged by
`.github/workflows/extension-runtime.yml`:

1. Push the repository to GitHub.
2. Open **Actions → Extension runtime → Run workflow**. (Commits containing `[ipa]` also
   build the device artifact; `[sweep]` or the workflow checkbox starts the full extension
   sweep.)
3. When the run finishes, download the `Tachidoku-unsigned.ipa` artifact from the run.
4. Sign and install it with your preferred method (for example TrollStore or your own
   signer).

The workflow also runs the unit tests on every push to `main`. [docs/EXTENSION-RUNTIME.md](docs/EXTENSION-RUNTIME.md)
describes the runtime layout, build jobs, sweeps and troubleshooting.

### From Xcode

1. Open `Tachidoku.xcodeproj` in Xcode 26 or newer.
2. Select the **Tachidoku** scheme and an iOS 26 simulator or device.
3. Run.

To include the embedded extension host in a local device build, link the static libraries and
`Runtime/` folder produced by the workflow; [docs/EXTENSION-RUNTIME.md](docs/EXTENSION-RUNTIME.md)
lists the pieces.

## Project layout

```text
MangaShelf/
├── Tachidoku/
│   ├── TachidokuApp.swift          App entry point
│   ├── Views/                      SwiftUI screens (Library, Browse, Reader, Settings, …)
│   ├── Store/                      AppStore, TrackerStore: state, persistence, trackers
│   ├── Sources/                    Source implementations, extension store, downloads, caches
│   ├── Models/                     Manga, Chapter, Settings, themes, display formats, filters
│   ├── ExtensionRuntime/           JNI bridge, host services, Cloudflare, TLS, module runtime
│   ├── Support/                    Interpreter, image store, package/DEX readers, stand-ins
│   ├── Utils/                      Keychain-backed API key manager
│   ├── Resources/                  Bundled Keiyoushi catalogue and upscale models
│   └── Assets.xcassets/            App icon and accent color
├── ExtensionHost/                  Kotlin/JVM extension host (Gradle project)
├── TachidokuTests/                 Unit tests (Swift Testing)
├── TachidokuUITests/               UI tests
├── docs/                           Architecture, runtime, performance, parity, design docs
└── .github/                        Extension runtime workflow and iOS build scripts
```

## Testing

- **Unit tests** live in `TachidokuTests/TachidokuTests.swift` and run in Xcode and in the
  workflow's `tests` job on every push. They cover models, update rules, old state decoding,
  filters, trackers, subtitles, repository indexes, jsoup selectors, the interpreter
  self-test, statistics and backups.
- **Host smoke and sweeps**: the workflow runs a live smoke sample and broad English sweep,
  and an optional sharded full sweep over every offered repository and language. Results are
  posted as check annotations and artifacts.
- See [docs/MIHON-PARITY.md](docs/MIHON-PARITY.md) for current gaps and verification notes.

## Documentation

| Document | What it covers |
| --- | --- |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | App layers, source model, persistence, data flow and where to change things |
| [docs/EXTENSION-RUNTIME.md](docs/EXTENSION-RUNTIME.md) | Embedded JVM host, interpreter, script runtime, repositories, build pipeline and sweeps |
| [docs/PERFORMANCE.md](docs/PERFORMANCE.md) | Launch, reader, list, extension and host performance work and rules |
| [docs/MIHON-PARITY.md](docs/MIHON-PARITY.md) | Mihon feature parity, deliberate gaps and where each feature lives |
| [docs/DESIGN.md](docs/DESIGN.md) | Layout, themes, tap zones, display formatting, accessibility and UI writing |

---

<div align="center">

Built with SwiftUI for iOS 26. Extension ecosystem by Mihon and Tachiyomi.

</div>

