const String kAppVersion = '1.9.1';
const int kAppBuild = 20;
const String kAppVersionLabel = 'v$kAppVersion • Build $kAppBuild';

enum ChangelogTag {
  added,
  improved,
  fixed,
}

class ChangelogItem {
  final ChangelogTag tag;
  final String text;

  const ChangelogItem(this.tag, this.text);
}

class ChangelogEntry {
  final String version;
  final int build;
  final String date;
  final String summary;
  final List<ChangelogItem> items;

  const ChangelogEntry({
    required this.version,
    required this.build,
    required this.date,
    required this.summary,
    required this.items,
  });

  String get versionLabel => 'v$version • Build $build';
}

const List<ChangelogEntry> kChangelog = [
  ChangelogEntry(
    version: '1.9.1',
    build: 20,
    date: 'Jan 2, 2027',
    summary: 'Complete Bahasa Indonesia translations across Playlists, Explore & Settings',
    items: [
      ChangelogItem(
        ChangelogTag.fixed,
        'Translated all remaining visible text in Playlists (Queues & Playlists, Multiple Queues, Smart Collections, Custom Playlists, dialogs, period chips, and empty states).',
      ),
      ChangelogItem(
        ChangelogTag.fixed,
        'Translated Explore detail screens (headers, Recap button, period filter cards, month names, Past N days labels, song counts, and empty state).',
      ),
      ChangelogItem(
        ChangelogTag.fixed,
        'Translated all 6 Settings section headers, Interface & Notifications toggles and buttons, and Backup & About actions including What is New & Changelog.',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.9.0',
    build: 19,
    date: 'Jan 2, 2027',
    summary: 'True Queue tab, Song Actions & Info sheets, 7 languages with %',
    items: [
      ChangelogItem(
        ChangelogTag.added,
        'Replaced the Queue tab with a true queue view defaulting to customizable Queue A, complete with empty state, rename, create, switch, clear, reorder, and pinned search.',
      ),
      ChangelogItem(
        ChangelogTag.added,
        'Added Song Actions sheet (Song info, Play after current song, Add to currently playing queue, Add to a queue, Add/Remove playlists, Edit tags, Share, Hide) and full Song Info sheet.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Added 7 languages (English, Bahasa Indonesia, Espanol, Francais, Deutsch, Japanese, Korean) with automatic completion percentages shown next to partially translated languages.',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.8.1',
    build: 18,
    date: 'Jan 2, 2027',
    summary: 'Playback recovery fix, Explore icon, Language setting',
    items: [
      ChangelogItem(
        ChangelogTag.fixed,
        'Fixed Play button doing nothing by auto-reloading the queue when idle, seeking to start when completed, guarding startup EQ init with a timeout, and reporting playback errors instead of failing silently.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Updated the Explore tab icon to the compass icon.',
      ),
      ChangelogItem(
        ChangelogTag.added,
        'Added offline Language settings in Settings -> Interface & Notifications (English default, Bahasa Indonesia supported).',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.8.0',
    build: 17,
    date: 'Jan 2, 2027',
    summary: 'Studio Poster Recap redesign, Queue tab icons, card corner fix',
    items: [
      ChangelogItem(
        ChangelogTag.fixed,
        'Fixed square corner highlight leaks on rounded surface cards across Explore, Playlists, and Settings by hosting ripples inside a clipped rounded Material.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Redesigned Listening Recap into original Vexatune Studio Posters with a 3-column KPI bar, primary artist truncation, fitted layout so the footer never clips, and 10 named gradient themes.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Renamed the Library tab to Queue and swapped the Queue and Playlists icons, plus updated the Changelog and Recap icons.',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.7.1',
    build: 16,
    date: 'Jan 2, 2027',
    summary: 'Shareable Listening Recap cards (PNG & CSV)',
    items: [
      ChangelogItem(
        ChangelogTag.added,
        'Added offline Listening Recap accessible from Explore and Most played with swipeable Top Songs & Top Artists cards.',
      ),
      ChangelogItem(
        ChangelogTag.added,
        'Choose 5 or 10 songs, 0-5 top artist percentage pills, and 15 curated light & dark color palettes.',
      ),
      ChangelogItem(
        ChangelogTag.added,
        'Save recap cards as high-res PNG images to Pictures/Vexatune, export play stats to CSV, or share directly via the Android share sheet.',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.7.0',
    build: 15,
    date: 'Jan 2, 2027',
    summary: 'Explore & listening stats tab, EQ moved inside Player, pinned search',
    items: [
      ChangelogItem(
        ChangelogTag.added,
        'New Explore tab replacing Equalizer in the bottom bar with All songs, Favorites, Recently added, Recently played, Most played, and Not played smart lists.',
      ),
      ChangelogItem(
        ChangelogTag.added,
        'Time-window filters (This week / month / All time for Most played; Past 1-365 days for Recently played), play-count badges, total duration summary, shuffle button, and pinned bottom search bar.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Moved Equalizer & DSP inside the Now Playing screen as the 4th tab (Player • Lyrics • Queue • EQ).',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Removed the horizontal folder filter chips from Library and pinned the search bar at the top so it stays visible while scrolling.',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.6.3',
    build: 14,
    date: 'Jan 2, 2027',
    summary: 'EQ toggle fix & Musicolet-style centered lyrics',
    items: [
      ChangelogItem(
        ChangelogTag.fixed,
        'Fixed the Equalizer & DSP toggle getting stuck off after disabling it by updating state immediately and guarding native AudioFX calls with a timeout.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Turning on Equalizer & DSP now automatically disables Direct / Bypass EQ so the equalizer activates right away.',
      ),
      ChangelogItem(
        ChangelogTag.fixed,
        'Centered highlighted synced lyrics vertically using actual line layout measurements (clamped naturally at the start and end of the song).',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.6.2',
    build: 13,
    date: 'Jan 2, 2027',
    summary: 'In-app Changelog & full Vexatune branding cleanup',
    items: [
      ChangelogItem(
        ChangelogTag.added,
        'Offline What\'s New & Changelog sheet accessible from Backup & About or the Settings version badge.',
      ),
      ChangelogItem(
        ChangelogTag.added,
        'One-time What\'s New prompt after updating to a new build.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Renamed remaining internal Velour files, classes, docs, and workflow references to Vexatune (preserving existing storage keys so saved data stays intact).',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.6.1',
    build: 12,
    date: 'Jan 2, 2027',
    summary: 'Rounded card clipping & theme defaults',
    items: [
      ChangelogItem(
        ChangelogTag.fixed,
        'Clipped Settings accordion and surface cards cleanly with anti-aliased rounded corners.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Set Solid + Gradient as the default theme with Adaptive Album Color off by default.',
      ),
      ChangelogItem(
        ChangelogTag.improved,
        'Added startup storage permission check on launch.',
      ),
    ],
  ),
  ChangelogEntry(
    version: '1.5.2',
    build: 10,
    date: 'Jan 1, 2027',
    summary: 'Redesigned Settings & release pipeline',
    items: [
      ChangelogItem(
        ChangelogTag.improved,
        'Redesigned Settings into collapsible sections with clear descriptions for each option.',
      ),
      ChangelogItem(
        ChangelogTag.added,
        'Configured signed release APK publishing to GitHub Releases.',
      ),
    ],
  ),
];
