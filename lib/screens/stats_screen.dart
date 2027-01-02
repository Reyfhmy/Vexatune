import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_strings.dart';
import '../models/track_model.dart';
import '../services/app_state.dart';
import '../widgets/track_actions_sheet.dart';
import '../widgets/vexatune_surface.dart';
import 'recap_screen.dart';

enum _SmartListKind {
  allSongs,
  favorites,
  recentlyAdded,
  recentlyPlayed,
  mostPlayed,
  notPlayed,
}

enum _MostPlayedWindow {
  thisWeek,
  thisMonth,
  allTime,
}

const List<({String label, int? days})> _kRecentWindows = [
  (label: 'Past 1 day', days: 1),
  (label: 'Past 3 days', days: 3),
  (label: 'Past 7 days', days: 7),
  (label: 'Past 15 days', days: 15),
  (label: 'Past 30 days', days: 30),
  (label: 'Past 60 days', days: 60),
  (label: 'Past 365 days', days: 365),
  (label: 'All time', days: null),
];

/// Musicolet-inspired Smart Lists & Listening Stats hub:
/// - All songs, Favorites, Recently added, Recently played, Most played, Not played
/// - Dedicated detail pages with time-window filters, total duration, play-count badges,
///   shuffle button, and pinned bottom search bar.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  void _openList(BuildContext context, _SmartListKind kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SmartListDetailScreen(kind: kind),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appState = context.watch<AppState>();
    final strings = AppStrings.of(appState.appLanguage);
    final textColor = appState.themeSettings.textColor;
    final muted = appState.themeSettings.mutedTextColor;
    final accent = appState.effectiveAccent;
    final bottomPadding = appState.currentTrack != null ? 168.0 : 96.0;

    final allCount = appState.visibleTrackCount;
    final favCount = appState.favoriteTracks.length;
    final addedCount = appState.recentlyAddedTracks.length;
    final recentCount = appState.recentlyPlayedForWindow(null).length;
    final mostCount = appState.mostPlayedWithCounts(sinceMs: null).length;
    final notPlayedCount = appState.notPlayedTracks.length;

    return ListView(
      key: const PageStorageKey<String>('stats_scroll'),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.exploreTitle,
                style: TextStyle(
                  color: textColor,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                strings.exploreSubtitle,
                style: TextStyle(color: muted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        VexatuneSurfaceCard(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              _SmartRowTile(
                icon: Icons.library_music_rounded,
                title: strings.allSongs,
                subtitle: strings.tracksCount(allCount),
                accent: accent,
                textColor: textColor,
                muted: muted,
                onTap: () => _openList(context, _SmartListKind.allSongs),
              ),
              _RowDivider(color: textColor),
              _SmartRowTile(
                icon: Icons.favorite_rounded,
                title: strings.favorites,
                subtitle: strings.tracksCount(favCount),
                accent: accent,
                textColor: textColor,
                muted: muted,
                onTap: () => _openList(context, _SmartListKind.favorites),
              ),
              _RowDivider(color: textColor),
              _SmartRowTile(
                icon: Icons.add_circle_outline_rounded,
                title: strings.recentlyAdded,
                subtitle: strings.tracksCount(addedCount),
                accent: accent,
                textColor: textColor,
                muted: muted,
                onTap: () => _openList(context, _SmartListKind.recentlyAdded),
              ),
              _RowDivider(color: textColor),
              _SmartRowTile(
                icon: Icons.history_rounded,
                title: strings.recentlyPlayed,
                subtitle: '${strings.tracksCount(recentCount)} • ${strings.filterByDaysHint}',
                accent: accent,
                textColor: textColor,
                muted: muted,
                onTap: () => _openList(context, _SmartListKind.recentlyPlayed),
              ),
              _RowDivider(color: textColor),
              _SmartRowTile(
                icon: Icons.local_fire_department_rounded,
                title: strings.mostPlayed,
                subtitle: '${strings.tracksCount(mostCount)} • ${strings.weekMonthAllTimeHint}',
                accent: accent,
                textColor: textColor,
                muted: muted,
                onTap: () => _openList(context, _SmartListKind.mostPlayed),
              ),
              _RowDivider(color: textColor),
              _SmartRowTile(
                icon: Icons.block_rounded,
                title: strings.notPlayed,
                subtitle: strings.tracksCount(notPlayedCount),
                accent: accent,
                textColor: textColor,
                muted: muted,
                onTap: () => _openList(context, _SmartListKind.notPlayed),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        VexatuneSurfaceCard(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _SmartRowTile(
            icon: Icons.bar_chart_rounded,
            title: strings.listeningRecap,
            subtitle: strings.recapSubtitle,
            accent: accent,
            textColor: textColor,
            muted: muted,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RecapScreen(periodLabel: strings.allTime),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SmartRowTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final Color textColor;
  final Color muted;
  final VoidCallback onTap;

  const _SmartRowTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.textColor,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: accent.withOpacity(0.14),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: accent, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: textColor,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: muted, fontSize: 12),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: textColor.withOpacity(0.45),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  final Color color;
  const _RowDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 68,
      endIndent: 16,
      color: color.withOpacity(0.08),
    );
  }
}

class _SmartListDetailScreen extends StatefulWidget {
  final _SmartListKind kind;

  const _SmartListDetailScreen({required this.kind});

  @override
  State<_SmartListDetailScreen> createState() => _SmartListDetailScreenState();
}

class _SmartListDetailScreenState extends State<_SmartListDetailScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _MostPlayedWindow _mostWindow = _MostPlayedWindow.allTime;
  int? _recentDays; // null = All time

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _titleFor(AppStrings strings) => switch (widget.kind) {
        _SmartListKind.allSongs => strings.allSongs,
        _SmartListKind.favorites => strings.favorites,
        _SmartListKind.recentlyAdded => strings.recentlyAdded,
        _SmartListKind.recentlyPlayed => strings.recentlyPlayed,
        _SmartListKind.mostPlayed => strings.mostPlayed,
        _SmartListKind.notPlayed => strings.notPlayed,
      };

  String _formatTotalDuration(Iterable<Track> tracks) {
    var totalSeconds = 0;
    for (final t in tracks) {
      totalSeconds += t.duration.inSeconds;
    }
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final secStr = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final minStr = minutes.toString().padLeft(2, '0');
      return '$hours:$minStr:$secStr';
    }
    return '$minutes:$secStr';
  }

  int? _mostWindowSinceMs() {
    final now = DateTime.now();
    return switch (_mostWindow) {
      _MostPlayedWindow.thisWeek =>
        now.subtract(const Duration(days: 7)).millisecondsSinceEpoch,
      _MostPlayedWindow.thisMonth =>
        DateTime(now.year, now.month, 1).millisecondsSinceEpoch,
      _MostPlayedWindow.allTime => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final strings = AppStrings.of(appState.appLanguage);
    final textColor = appState.themeSettings.textColor;
    final muted = appState.themeSettings.mutedTextColor;
    final accent = appState.effectiveAccent;
    final currentMonthName = strings.monthName(DateTime.now().month);

    List<({Track track, int? count})> entries;
    switch (widget.kind) {
      case _SmartListKind.allSongs:
        entries = appState.allVisibleTracks
            .map((t) => (track: t, count: null))
            .toList();
        break;
      case _SmartListKind.favorites:
        entries = appState.favoriteTracks
            .map((t) => (track: t, count: null))
            .toList();
        break;
      case _SmartListKind.recentlyAdded:
        entries = appState.recentlyAddedTracks
            .map((t) => (track: t, count: null))
            .toList();
        break;
      case _SmartListKind.recentlyPlayed:
        entries = appState
            .recentlyPlayedForWindow(_recentDays)
            .map((t) => (track: t, count: null))
            .toList();
        break;
      case _SmartListKind.mostPlayed:
        entries = appState
            .mostPlayedWithCounts(sinceMs: _mostWindowSinceMs())
            .map((e) => (track: e.track, count: e.count))
            .toList();
        break;
      case _SmartListKind.notPlayed:
        entries = appState.notPlayedTracks
            .map((t) => (track: t, count: null))
            .toList();
        break;
    }

    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      entries = entries.where((e) {
        final t = e.track;
        return t.title.toLowerCase().contains(q) ||
            t.artist.toLowerCase().contains(q) ||
            t.album.toLowerCase().contains(q);
      }).toList();
    }

    final tracks = entries.map((e) => e.track).toList();
    final totalDur = _formatTotalDuration(tracks);

    return AmbientOrbBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: textColor),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        _titleFor(strings),
                        style: TextStyle(
                          color: textColor,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (widget.kind == _SmartListKind.mostPlayed)
                      TextButton.icon(
                        onPressed: tracks.isEmpty
                            ? null
                            : () {
                                final periodLabel = switch (_mostWindow) {
                                  _MostPlayedWindow.thisWeek => strings.thisWeek,
                                  _MostPlayedWindow.thisMonth =>
                                    currentMonthName,
                                  _MostPlayedWindow.allTime => strings.allTime,
                                };
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => RecapScreen(
                                      periodLabel: periodLabel,
                                      sinceMs: _mostWindowSinceMs(),
                                    ),
                                  ),
                                );
                              },
                        icon: Icon(
                          Icons.bar_chart_rounded,
                          size: 17,
                          color: accent,
                        ),
                        label: Text(
                          strings.recap,
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Time-window cards for Most played
              if (widget.kind == _SmartListKind.mostPlayed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    children: [
                      _WindowCard(
                        label: strings.thisWeek,
                        selected: _mostWindow == _MostPlayedWindow.thisWeek,
                        accent: accent,
                        textColor: textColor,
                        onTap: () => setState(
                          () => _mostWindow = _MostPlayedWindow.thisWeek,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _WindowCard(
                        label: currentMonthName,
                        selected: _mostWindow == _MostPlayedWindow.thisMonth,
                        accent: accent,
                        textColor: textColor,
                        onTap: () => setState(
                          () => _mostWindow = _MostPlayedWindow.thisMonth,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _WindowCard(
                        label: strings.allTime,
                        selected: _mostWindow == _MostPlayedWindow.allTime,
                        accent: accent,
                        textColor: textColor,
                        onTap: () => setState(
                          () => _mostWindow = _MostPlayedWindow.allTime,
                        ),
                      ),
                    ],
                  ),
                ),

              // Time-window scrollable cards for Recently played
              if (widget.kind == _SmartListKind.recentlyPlayed)
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: _kRecentWindows.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final w = _kRecentWindows[i];
                      final selected = _recentDays == w.days;
                      return SizedBox(
                        width: 98,
                        child: _WindowCard(
                          label: strings.pastDaysLabel(w.days),
                          selected: selected,
                          accent: accent,
                          textColor: textColor,
                          expand: false,
                          onTap: () => setState(() => _recentDays = w.days),
                        ),
                      );
                    },
                  ),
                ),

              // Summary line + Shuffle action
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 12, 8),
                child: Row(
                  children: [
                    Text(
                      strings.songsCount(tracks.length),
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.timer_outlined, size: 15, color: muted),
                    const SizedBox(width: 4),
                    Text(
                      totalDur,
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: strings.shuffleAll,
                      onPressed: tracks.isEmpty
                          ? null
                          : () {
                              final shuffled = List<Track>.from(tracks)
                                ..shuffle();
                              appState.playTracks(shuffled, index: 0);
                            },
                      icon: Icon(
                        Icons.shuffle_rounded,
                        color: tracks.isEmpty
                            ? textColor.withOpacity(0.28)
                            : textColor,
                      ),
                    ),
                  ],
                ),
              ),

              Divider(height: 1, color: textColor.withOpacity(0.08)),

              // Scrollable track list
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Text(
                          strings.noMatchingSongs,
                          style: TextStyle(color: muted, fontSize: 13.5),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final track = entry.track;
                          final isCurrent =
                              appState.currentTrack?.path == track.path;
                          return ListTile(
                            onTap: () =>
                                appState.playTracks(tracks, index: index),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            tileColor: isCurrent
                                ? accent.withOpacity(0.14)
                                : Colors.transparent,
                            leading: TrackArtwork(
                              songId: track.id,
                              size: 48,
                              borderRadius: 10,
                            ),
                            title: Text(
                              appState.displayTitle(track),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isCurrent ? accent : textColor,
                                fontWeight: isCurrent
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                fontSize: 14.5,
                              ),
                            ),
                            subtitle: Text(
                              track.album.isNotEmpty
                                  ? '${track.artist}\n${track.album}'
                                  : track.artist,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor.withOpacity(0.62),
                                fontSize: 11.8,
                                height: 1.25,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (entry.count != null) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent.withOpacity(0.88),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '${entry.count}',
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                    ],
                                    Text(
                                      track.formattedDuration,
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.more_horiz_rounded,
                                    color: textColor.withOpacity(0.65),
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      showTrackActionsSheet(context, track),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),

              // Locked bottom search bar ("Search in this list...")
              VexatuneSurfaceCard(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(color: textColor, fontSize: 14),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: AppStrings.of(appState.appLanguage).searchInList,
                    hintStyle: TextStyle(color: textColor.withOpacity(0.45)),
                    icon: Icon(
                      Icons.search_rounded,
                      color: textColor.withOpacity(0.55),
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              color: textColor.withOpacity(0.55),
                              size: 18,
                            ),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WindowCard extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final Color textColor;
  final bool expand;
  final VoidCallback onTap;

  const _WindowCard({
    required this.label,
    required this.selected,
    required this.accent,
    required this.textColor,
    this.expand = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: textColor.withOpacity(selected ? 0.08 : 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? accent.withOpacity(0.65)
                : textColor.withOpacity(0.16),
            width: selected ? 1.2 : 0.8,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? textColor : textColor.withOpacity(0.72),
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            Container(
              height: 2.5,
              width: double.infinity,
              decoration: BoxDecoration(
                color: selected ? accent : textColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );

    return expand ? Expanded(child: content) : content;
  }
}
