# Design system and accessibility

Tachidoku is a native iOS 26 SwiftUI app. The visual language follows iOS system components
and Liquid Glass, uses Mihon's color schemes for content surfaces, and keeps controls
reachable and legible for long reading sessions.

## Principles

- **Reading first**: the title page gets to the chapter list and the reader gets to the page
  quickly; summaries are truncated with a More/Less control, and errors name the cause with a
  next step.
- **Native by default**: navigation, tab bars, sheets, menus, toggles and pickers use system
  components with translucent materials. Custom chrome is reserved for content that needs it
  (theme cards, layout cards, tap-zone diagrams, reader controls).
- **No dead ends**: empty states explain what to do next (Browse sources, install an
  extension, import a file); failures keep existing content and offer retry/clear actions.
- **Reversible or confirmed destructive actions**: removal, clearing history and resetting
  settings confirm or are reversible; destructive buttons use the destructive role.

## Layout and spacing

- The spacing scale is in `Views/Layout.swift`: `Space.inline` 6, `Space.tight` 8,
  `Space.snug` 12, `Space.edge` 16, `Space.section` 24.
- The shared `MangaGrid` uses adaptive cover columns with a 100 pt minimum and 180 pt maximum
  so three covers fit across an iPhone; library and source listings share the same grid.
- Library layouts: Standard grid, Compact covers, or Custom with portrait/landscape row
  counts chosen from diagram cards in Appearance.
- Settings pages are card-based scroll views or grouped forms with themed row backgrounds
  (`themedListRow()`) on a themed screen backdrop (`themedScreenBackground()`).
- Buttons, rows and chips use at least 44 pt touch targets even when the visible control is
  smaller; plain buttons use `PressedButtonStyle` for immediate feedback without layout shift.

## Theming

- `Models/AppThemes.swift` contains all current Mihon color schemes: Default, Dynamic,
  Catppuccin, Green Apple, Lavender, Midnight Dusk, Nord, Strawberry Daiquiri, Tako, Teal &
  Turquoise, Tidal Wave, Yin & Yang, Yotsuba, Tokyo Night and Monochrome. Each has light and
  dark palettes mapping Material roles to `AppThemePalette` (primary, onPrimary, background,
  surfaceContainer, surfaceVariant, onBackground, onSurfaceVariant, outline, error).
- Appearance offers System/Light/Dark, the theme cards with live mini previews, and Pure
  black dark mode (black backgrounds with near-black cards).
- Root applies the palette through the `\.appTheme` environment, `.tint(theme.primary)`,
  `.preferredColorScheme`, and `ThemeChrome` updates UIKit bar tints. Navigation and tab bars
  stay translucent; `ThemeChrome` only tints them and never replaces their backgrounds or
  paints over hosting views. Dynamic is approximated with iOS system colors because Material
  You is Android-only.
- All screens use `themedScreenBackground()` and list/form rows use `themedListRow()` so
  light and dark themes tint every surface consistently. Reader backgrounds remain a separate
  user choice (system/black/dim/white/auto).

## Tap zones

`Views/TapZoneSettingsView.swift` provides Mihon's Tap zones screen:

- Separate layouts for **Paged** and **Webtoon** reading.
- Layouts: **Disabled** (tap opens controls), **L Shaped** (top/left previous, bottom/right
  next, center controls), **Right And Left** (side thirds turn pages, center controls),
  **Edge** (left/right edges next, bottom center previous, top center controls), and
  **Kindle-ish** (top band controls, bottom-left previous, bottom-right next).
- **Invert tap zones** swaps previous and next actions; **Animate page transitions** controls
  paged turn animations; **Show tap zones when starting reading** flashes the active diagram
  briefly on chapter open and hides it on first tap.
- Reader menu offers the same layouts for the active reading mode. In webtoon modes zone
  actions jump to the previous/next page; in paged modes they turn spreads with RTL direction
  respected.

## Display formatting

- Appearance → Display offers Date format (Default, `MM/dd/yy`, `dd/MM/yy`, `yyyy-MM-dd`,
  `dd MMM yyyy`, `MMM dd, yyyy`) and Time format (Follow language, Follow system, 24-hour,
  12-hour) as native checkmark selection lists, with a live example per option.
- **Relative timestamps** shows “Today”/“Yesterday” instead of the date where dates are
  displayed (history grouping, chapter dates, backup/update timestamps).
- **Render images in manga descriptions** extracts `<img>`, Markdown and `[img]` image URLs
  from descriptions and shows them in a horizontal strip beneath the text; tags are removed
  from the visible text either way.
- Formatting is centralized in `Models/DisplayFormats.swift`; new date displays should use
  `DisplayFormat.date`, `.time`, `.dateTime` or `.dayTitle` rather than calling
  `Date.formatted` directly.

## Motion and feedback

- Animations use short ease-in-out/ease-out durations and are skipped when
  `accessibilityReduceMotion` is on (chrome, page turns, press feedback, hint fade).
- Loading shows placeholders shaped like the content (`CoverPlaceholders`,
  `ChapterPlaceholders`); progress bars appear above existing lists instead of blanking them.
- Toasts/errors avoid layout jumps; controls dim/ease on press.

## Accessibility

The app follows the WCAG principles with native assistive technologies:

- **Perceivable**: covers are decorative beside their title text, so VoiceOver reads each
  grid cell once; icons that convey state have text labels; themes keep text/onBackground
  contrast; Live Text exposes page text for selection and system lookup.
- **Operable**: primary controls keep 44 pt hit areas; reader pages expose VoiceOver actions
  for next/previous page and toggling controls, so edge taps are not gesture-only; double-page
  and zoom controls also have menu or button paths; Face ID/passcode lock uses the system
  prompt.
- **Understandable**: buttons use plain action labels, errors are sanitized by
  `UserFacingError` with a next step, destructive actions confirm, and empty states say how
  to add content.
- **Robust**: layouts use SwiftUI adaptive stacks, grids and scroll views; long titles and
  rows truncate with line limits and minimum scale factors; `PressedButtonStyle` respects
  reduce motion; Dynamic Type is supported through system text styles.

### Checklist for new UI

1. Every icon-only button has an accessibility label; decorative images are hidden from
   VoiceOver.
2. Touch targets are at least 44×44 pt, including swipe/menu alternatives for row actions.
3. Text remains readable in light, dark and pure black themes; use theme roles rather than
   hardcoded colors.
4. Motion is optional under Reduce Motion; loading shows a stable placeholder; errors keep
   context and offer retry.
5. New list rows use `themedListRow()` and screens use `themedScreenBackground()` so the
   selected theme covers the whole surface.
6. New date displays use `DisplayFormats` and follow the chosen format and relative setting.
7. Test on iPhone and iPad sizes, portrait and landscape, with VoiceOver on for primary
   flows.

## Writing in the UI

- Use sentence case for labels and short, direct verbs for actions (“Download chapter”,
  “Remove from library”, “Clear search”).
- Errors say what happened and what to do next; avoid exposing stack traces or raw URLs
  where `UserFacingError` can sanitize them.
- Destructive confirmations name the object and the consequence; cancellation is always
  available.
