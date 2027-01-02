import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_strings.dart';
import '../models/playlist_model.dart';
import '../models/track_model.dart';
import '../services/app_state.dart';
import '../widgets/vexatune_surface.dart';

/// Playlists & Musicolet-style Multiple Independent Queues screen.
class PlaylistsScreen extends StatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _showCreatePlaylistDialog(
    BuildContext context,
    AppStrings strings,
  ) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.newPlaylist),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: strings.playlistNameHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(strings.create),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty && context.mounted) {
      await context.read<AppState>().createPlaylist(name);
    }
  }

  Future<void> _showCreateQueueDialog(
    BuildContext context,
    AppStrings strings,
  ) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.newIndependentQueue),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: strings.queueNameHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(strings.create),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty && context.mounted) {
      await context.read<AppState>().createQueue(name);
    }
  }

  void _openTrackListModal(
    BuildContext context, {
    required String title,
    required List<Track> tracks,
    Playlist? editablePlaylist,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlaylistDetailSheet(
        title: title,
        initialTracks: tracks,
        editablePlaylist: editablePlaylist,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appState = context.watch<AppState>();
    final strings = AppStrings.of(appState.appLanguage);
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final bottomPadding = appState.currentTrack != null ? 168.0 : 96.0;
    final periodLabel = strings.periodLabel(appState.mostPlayedPeriod.name);

    return ListView(
      key: const PageStorageKey<String>('playlists_scroll'),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.queuesAndPlaylists,
                style: TextStyle(
                  color: textColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: strings.newPlaylist,
              onPressed: () => _showCreatePlaylistDialog(context, strings),
              icon: Icon(Icons.playlist_add_rounded, color: accent, size: 28),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Musicolet-style Multiple Independent Queues
        Row(
          children: [
            Expanded(
              child: Text(
                strings.multipleQueues,
                style: TextStyle(
                  color: textColor.withOpacity(0.55),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _showCreateQueueDialog(context, strings),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text(strings.newQueue),
            ),
          ],
        ),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: appState.queues.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final q = appState.queues[idx];
              final isActive = q.id == appState.activeQueueId;
              return GestureDetector(
                onTap: () => appState.switchQueue(q.id),
                onLongPress: appState.queues.length > 1
                    ? () => appState.deleteQueue(q.id)
                    : null,
                child: SizedBox(
                  width: 150,
                  child: VexatuneSurfaceCard(
                    borderRadius: 16,
                    padding: const EdgeInsets.all(12),
                    tintOverride: isActive ? accent.withOpacity(0.24) : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isActive
                                  ? Icons.play_circle_fill_rounded
                                  : Icons.queue_music_rounded,
                              size: 16,
                              color: isActive ? accent : textColor.withOpacity(0.6),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                q.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          strings.tracksCount(q.trackPaths.length),
                          style: TextStyle(
                            color: textColor.withOpacity(0.58),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 22),

        // Smart Collections
        Text(
          strings.smartCollections,
          style: TextStyle(
            color: textColor.withOpacity(0.55),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 10),
        _SmartTile(
          icon: Icons.favorite_rounded,
          title: strings.favorites,
          count: appState.favoriteTracks.length,
          accent: const Color(0xFFF43F5E),
          textColor: textColor,
          onTap: () => _openTrackListModal(
            context,
            title: strings.favorites,
            tracks: appState.favoriteTracks,
          ),
        ),
        const SizedBox(height: 8),
        _SmartTile(
          icon: Icons.history_rounded,
          title: strings.recentlyPlayed,
          count: appState.recentlyPlayedTracks.length,
          accent: accent,
          textColor: textColor,
          onTap: () => _openTrackListModal(
            context,
            title: strings.recentlyPlayed,
            tracks: appState.recentlyPlayedTracks,
          ),
        ),
        const SizedBox(height: 8),
        _SmartTile(
          icon: Icons.trending_up_rounded,
          title: '${strings.mostPlayed} ($periodLabel)',
          count: appState.mostPlayedTracks.length,
          accent: const Color(0xFF10B981),
          textColor: textColor,
          onTap: () => _openTrackListModal(
            context,
            title: '${strings.mostPlayed} • $periodLabel',
            tracks: appState.mostPlayedTracks,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: MostPlayedPeriod.values.map((period) {
              final selected = appState.mostPlayedPeriod == period;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(strings.periodLabel(period.name)),
                  selected: selected,
                  onSelected: (_) => appState.setMostPlayedPeriod(period),
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : textColor.withOpacity(0.78),
                  ),
                  selectedColor: const Color(0xFF10B981),
                  visualDensity: VisualDensity.compact,
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 24),
        Text(
          strings.customPlaylists,
          style: TextStyle(
            color: textColor.withOpacity(0.55),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 10),
        if (appState.playlists.isEmpty)
          VexatuneSurfaceCard(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Text(
                strings.emptyPlaylistsHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: textColor.withOpacity(0.6)),
              ),
            ),
          )
        else
          ...appState.playlists.map(
            (playlist) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: VexatuneSurfaceCard(
                borderRadius: 16,
                child: ListTile(
                  onTap: () => _openTrackListModal(
                    context,
                    title: playlist.name,
                    tracks: appState.resolveTracksByPaths(playlist.trackPaths),
                    editablePlaylist: playlist,
                  ),
                  leading: Icon(Icons.playlist_play_rounded, color: accent, size: 28),
                  title: Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    strings.tracksCount(playlist.trackPaths.length),
                    style: TextStyle(
                      color: textColor.withOpacity(0.58),
                      fontSize: 12,
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: textColor.withOpacity(0.58),
                    ),
                    onSelected: (v) async {
                      if (v == 'rename') {
                        final ctrl = TextEditingController(text: playlist.name);
                        final next = await showDialog<String>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(strings.renamePlaylist),
                            content: TextField(controller: ctrl, autofocus: true),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text(strings.cancel),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, ctrl.text),
                                child: Text(strings.save),
                              ),
                            ],
                          ),
                        );
                        if (next != null && next.trim().isNotEmpty) {
                          await appState.renamePlaylist(playlist.id, next);
                        }
                      } else if (v == 'delete') {
                        await appState.deletePlaylist(playlist.id);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'rename', child: Text(strings.rename)),
                      PopupMenuItem(value: 'delete', child: Text(strings.delete)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SmartTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final Color accent;
  final Color textColor;
  final VoidCallback onTap;

  const _SmartTile({
    required this.icon,
    required this.title,
    required this.count,
    required this.accent,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return VexatuneSurfaceCard(
      borderRadius: 16,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withOpacity(0.18),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: accent, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        ),
        trailing: Text(
          '$count',
          style: TextStyle(
            color: textColor.withOpacity(0.6),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _PlaylistDetailSheet extends StatelessWidget {
  final String title;
  final List<Track> initialTracks;
  final Playlist? editablePlaylist;

  const _PlaylistDetailSheet({
    required this.title,
    required this.initialTracks,
    this.editablePlaylist,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final strings = AppStrings.of(appState.appLanguage);
    final theme = appState.themeSettings;
    final textColor = theme.textColor;
    final tracks = editablePlaylist != null
        ? appState.resolveTracksByPaths(
            appState.playlists
                .firstWhere(
                  (p) => p.id == editablePlaylist!.id,
                  orElse: () => editablePlaylist!,
                )
                .trackPaths,
          )
        : initialTracks;

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: theme.isLight
            ? Colors.white
            : Color.lerp(theme.primaryColor, Colors.white, 0.06),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: textColor.withOpacity(0.24),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (tracks.isNotEmpty)
                  FilledButton.icon(
                    onPressed: () {
                      appState.playTracks(tracks, index: 0);
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(strings.playAll),
                  ),
              ],
            ),
          ),
          Expanded(
            child: tracks.isEmpty
                ? Center(
                    child: Text(
                      strings.noTracksYet,
                      style: TextStyle(color: textColor.withOpacity(0.55)),
                    ),
                  )
                : editablePlaylist != null
                    ? ReorderableListView.builder(
                        itemCount: tracks.length,
                        onReorder: (o, n) => appState.reorderPlaylistTracks(
                          editablePlaylist!.id,
                          o,
                          n,
                        ),
                        itemBuilder: (context, idx) {
                          final t = tracks[idx];
                          return ListTile(
                            key: ValueKey('pl_item_${editablePlaylist!.id}_$idx'),
                            onTap: () => appState.playTracks(tracks, index: idx),
                            leading: TrackArtwork(songId: t.id, size: 42),
                            title: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: textColor),
                            ),
                            subtitle: Text(
                              t.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor.withOpacity(0.6),
                                fontSize: 12,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: textColor.withOpacity(0.55),
                                  ),
                                  onPressed: () => appState
                                      .removeTrackFromPlaylist(
                                        editablePlaylist!.id,
                                        idx,
                                      ),
                                ),
                                Icon(
                                  Icons.drag_handle_rounded,
                                  color: textColor.withOpacity(0.4),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : ListView.builder(
                        itemCount: tracks.length,
                        itemBuilder: (context, idx) {
                          final t = tracks[idx];
                          return ListTile(
                            onTap: () => appState.playTracks(tracks, index: idx),
                            leading: TrackArtwork(songId: t.id, size: 42),
                            title: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: textColor),
                            ),
                            subtitle: Text(
                              '${t.artist} • ${t.formattedDuration}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor.withOpacity(0.6),
                                fontSize: 12,
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
