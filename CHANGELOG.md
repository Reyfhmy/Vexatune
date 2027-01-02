# Changelog

All notable changes to **Vexatune** (`com.vexatune.music`) are documented here.

## v1.9.1 • Build 20 (2027-01-02)
- **Fixed:** Translated all remaining visible text in **Playlists** (`Queues & Playlists`, `Multiple Queues`, `Smart Collections`, `Custom Playlists`, dialogs, period chips, and empty states).
- **Fixed:** Translated **Explore** detail screens (headers, **Recap** button, period filter cards, month names, `Past N days`, song counts, and empty state).
- **Fixed:** Translated all 6 **Settings** section headers, **Interface & Notifications** toggles/buttons, and **Backup & About** actions including **What's New & Changelog**.

## v1.9.0 • Build 19 (2027-01-02)
- **New:** Replaced the **Queue** tab with a true queue screen defaulting to customizable **Queue A**, with empty state, rename, create, switch, clear, drag reorder, shuffle, and locked search.
- **New:** Added **Song Actions** sheet (Song info, Play after current song, Add to currently playing queue, Add to a queue, Add/Remove playlists, Edit tags, Share, Hide) and full **Song Info** sheet.
- **Improved:** Expanded **Language** options to 7 languages (**English**, **Bahasa Indonesia**, **Español**, **Français**, **Deutsch**, **日本語**, **한국어**) with automatic completion percentage shown for incomplete translations.

## v1.8.1 • Build 18 (2027-01-02)
- **Fixed:** Fixed the Play button doing nothing by auto-reloading the queue when idle, seeking to start when completed, adding a 2-second timeout to startup EQ init so playback restoration never blocks, and surfacing playback errors instead of failing silently.
- **Improved:** Changed the **Explore** tab icon to the compass icon (`Icons.explore`).
- **New:** Added offline **Language** settings in **Settings -> Interface & Notifications** (English default, Bahasa Indonesia supported).

## v1.8.0 • Build 17 (2027-01-02)
- **Fixed:** Fixed square corner highlight leaks on rounded surface cards across Explore, Playlists, and Settings by hosting ripples inside a clipped rounded `Material`.
- **Improved:** Redesigned **Listening Recap** into original Vexatune Studio Posters with a 3-column KPI bar, primary artist truncation, fitted layout so the footer never clips, and 10 named gradient themes.
- **Improved:** Renamed the **Library** tab to **Queue**, swapped the **Queue** and **Playlists** icons, and updated the **Changelog** and **Recap** icons.

## v1.7.1 • Build 16 (2027-01-02)
- **New:** Added offline **Listening Recap** screen accessible from **Explore** and **Most played** with swipeable **Top Songs** and **Top Artists** cards.
- **New:** Pick 5 or 10 songs, 0-5 top artist share pills, and 15 curated light/dark color palettes.
- **New:** Save recap cards as high-resolution PNG images (`Pictures/Vexatune`), export play stats as CSV, or share directly via the native share sheet.

## v1.7.0 • Build 15 (2027-01-02)
- **New:** Replaced the bottom-bar Equalizer tab with the new **Explore** smart-lists & stats tab (**All songs**, **Favorites**, **Recently added**, **Recently played**, **Most played**, **Not played**).
- **New:** Added time-window filter cards (`This week` / current month / `All time` for **Most played**; `Past 1-365 days` / `All time` for **Recently played**), play-count badges, total duration summary, shuffle action, and a pinned bottom **Search in this list...** bar.
- **Improved:** Moved **Equalizer & DSP** inside the **Now Playing** screen as the 4th swipeable tab (`Player • Lyrics • Queue • EQ`).
- **Improved:** Removed the horizontal folder filter chips row from **Library** and locked the search bar at the top so it stays visible while scrolling.

## v1.6.3 • Build 14 (2027-01-02)
- **Fixed:** Fixed the **Equalizer & DSP** toggle getting stuck off after disabling it by updating UI state immediately and guarding native AudioFX calls with a 2-second timeout.
- **Improved:** Turning on **Equalizer & DSP** now automatically disables **Direct / Bypass EQ** so the equalizer activates right away.
- **Fixed:** Centered highlighted synced lyrics vertically using `Scrollable.ensureVisible(alignment: 0.5)` with real line keys (naturally clamped at the start and end of the song).

## v1.6.2 • Build 13 (2027-01-02)
- **New:** Offline **What's New & Changelog** sheet accessible from **Settings → Backup & About** or by tapping the version pill in Settings.
- **New:** One-time **What's New** prompt displayed automatically once after updating to a new build.
- **Improved:** Renamed remaining internal `Velour` files, classes, docs, and workflow references to `Vexatune` (keeping existing `SharedPreferences` keys intact so saved data is preserved on upgrade).

## v1.6.1 • Build 12 (2027-01-02)
- **Fixed:** Clipped Settings accordion and surface cards cleanly with anti-aliased rounded corners.
- **Improved:** Set Solid + Gradient as the default theme with Adaptive Album Color off by default.
- **Improved:** Added startup storage permission check on launch.

## v1.5.2 • Build 10 (2027-01-01)
- **Improved:** Redesigned Settings into collapsible sections with clear descriptions for each option.
- **New:** Configured signed release APK publishing to GitHub Releases.
