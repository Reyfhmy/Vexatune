import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_strings.dart';
import '../models/track_model.dart';
import '../services/app_state.dart';
import 'metadata_editor_sheet.dart';
import 'vexatune_surface.dart';

/// Musicolet-inspired song actions bottom sheet:
/// Song info, Play after current song, Add to currently playing queue,
/// Add to a queue, Add/Remove playlists, Edit tags, Share, Hide.
Future<void> showTrackActionsSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TrackActionsSheet(track: track),
  );
}

class _TrackActionsSheet extends StatelessWidget {
  final Track track;

  const _TrackActionsSheet({required this.track});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final strings = AppStrings.of(appState.appLanguage);
    final theme = appState.themeSettings;
    final textColor = theme.textColor;
    final accent = appState.effectiveAccent;
    final isFav = appState.favorites.contains(track.path);
    final sheetBg = theme.isLight
        ? const Color(0xFFF6F7FA)
        : const Color(0xFF1A1D21);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: textColor.withOpacity(0.10),
            width: 0.8,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header: Title + Favorite toggle
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          appState.displayTitle(track),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isFav ? accent : textColor.withOpacity(0.75),
                        ),
                        onPressed: () => appState.toggleFavorite(track),
                      ),
                    ],
                  ),
                ),
                _ActionRow(
                  icon: Icons.info_outline_rounded,
                  label: strings.songInfo,
                  color: textColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    showTrackInfoSheet(context, track);
                  },
                ),
                Divider(height: 1, color: textColor.withOpacity(0.10)),
                _ActionRow(
                  icon: Icons.skip_next_rounded,
                  label: strings.playNext,
                  color: textColor,
                  onTap: () {
                    appState.playNextInQueue(track);
                    Navigator.of(context).pop();
                  },
                ),
                _ActionRow(
                  icon: Icons.playlist_play_rounded,
                  label: strings.addToCurrentQueue,
                  color: textColor,
                  onTap: () {
                    appState.addToActiveQueue(track);
                    Navigator.of(context).pop();
                  },
                ),
                _ActionRow(
                  icon: Icons.queue_music_rounded,
                  label: strings.addToAQueue,
                  color: textColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    showAddToQueueDialog(context, track);
                  },
                ),
                _ActionRow(
                  icon: Icons.playlist_add_rounded,
                  label: strings.addToPlaylists,
                  color: textColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    showAddToPlaylistsDialog(context, track);
                  },
                ),
                Divider(height: 1, color: textColor.withOpacity(0.10)),
                _ActionRow(
                  icon: Icons.edit_outlined,
                  label: strings.editTags,
                  color: textColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    showMetadataEditorSheet(context, track);
                  },
                ),
                _ActionRow(
                  icon: Icons.share_outlined,
                  label: strings.share,
                  color: textColor,
                  onTap: () async {
                    Navigator.of(context).pop();
                    if (File(track.path).existsSync()) {
                      await Share.shareXFiles([XFile(track.path)]);
                    }
                  },
                ),
                _ActionRow(
                  icon: Icons.visibility_off_outlined,
                  label: strings.hideFromLibrary,
                  color: textColor.withOpacity(0.85),
                  onTap: () {
                    appState.hideTrack(track);
                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Icon(icon, color: color.withOpacity(0.82), size: 22),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}

/// Queue picker dialog with + New Queue support.
Future<void> showAddToQueueDialog(BuildContext context, Track track) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Consumer<AppState>(
      builder: (_, appState, __) {
        final strings = AppStrings.of(appState.appLanguage);
        final accent = appState.effectiveAccent;
        final textColor = appState.themeSettings.textColor;
        return AlertDialog(
          title: Text(strings.queuesTitle),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...appState.queues.asMap().entries.map((entry) {
                  final q = entry.value;
                  final isActive = q.id == appState.activeQueueId;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isActive
                          ? Icons.play_arrow_rounded
                          : Icons.queue_music_rounded,
                      color: isActive ? accent : textColor.withOpacity(0.6),
                    ),
                    title: Text('${entry.key + 1}. ${q.name}'),
                    subtitle: Text('${q.trackPaths.length} tracks'),
                    onTap: () {
                      appState.addTrackToQueue(q.id, track);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
                const Divider(),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.add_rounded, color: accent),
                  title: Text(
                    '+ ${strings.newQueue}',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final createdId = await showCreateQueueDialog(context);
                    if (createdId != null) {
                      await appState.addTrackToQueue(createdId, track);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(strings.cancel),
            ),
          ],
        );
      },
    ),
  );
}

/// Add or remove a song from playlists in one dialog.
Future<void> showAddToPlaylistsDialog(BuildContext context, Track track) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _AddRemovePlaylistDialog(track: track),
  );
}

class _AddRemovePlaylistDialog extends StatefulWidget {
  final Track track;
  const _AddRemovePlaylistDialog({required this.track});

  @override
  State<_AddRemovePlaylistDialog> createState() =>
      _AddRemovePlaylistDialogState();
}

class _AddRemovePlaylistDialogState extends State<_AddRemovePlaylistDialog> {
  bool _removeMode = false;
  final Set<String> _selectedIds = {};

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final strings = AppStrings.of(appState.appLanguage);
    final accent = appState.effectiveAccent;
    final textColor = appState.themeSettings.textColor;

    final list = _removeMode
        ? appState.playlists
            .where((pl) => pl.trackPaths.contains(widget.track.path))
            .toList()
        : appState.playlists;

    return AlertDialog(
      title: Text(
        appState.displayTitle(widget.track),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    icon: Icons.playlist_add_rounded,
                    label: strings.addToPlaylists,
                    selected: !_removeMode,
                    accent: accent,
                    textColor: textColor,
                    onTap: () => setState(() {
                      _removeMode = false;
                      _selectedIds.clear();
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeTab(
                    icon: Icons.playlist_remove_rounded,
                    label: strings.removeFromPlaylists,
                    selected: _removeMode,
                    accent: accent,
                    textColor: textColor,
                    onTap: () => setState(() {
                      _removeMode = true;
                      _selectedIds.clear();
                    }),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _removeMode
                      ? 'Not in any playlist yet.'
                      : 'No playlists yet.',
                  style: TextStyle(color: textColor.withOpacity(0.6)),
                ),
              )
            else
              ...list.map((pl) {
                final checked = _selectedIds.contains(pl.id);
                return CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: checked,
                  activeColor: accent,
                  title: Text(pl.name),
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedIds.add(pl.id);
                      } else {
                        _selectedIds.remove(pl.id);
                      }
                    });
                  },
                );
              }),
            if (!_removeMode) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New Playlist'),
                  onPressed: () async {
                    final ctrl = TextEditingController();
                    final name = await showDialog<String>(
                      context: context,
                      builder: (dctx) => AlertDialog(
                        title: const Text('New Playlist'),
                        content: TextField(
                          controller: ctrl,
                          autofocus: true,
                          decoration:
                              const InputDecoration(hintText: 'Playlist name'),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(dctx).pop(),
                            child: Text(strings.cancel),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(dctx).pop(ctrl.text.trim()),
                            child: Text(strings.create),
                          ),
                        ],
                      ),
                    );
                    if (name != null && name.isNotEmpty) {
                      await appState.createPlaylist(name);
                    }
                  },
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _selectedIds.isEmpty
              ? null
              : () async {
                  for (final id in _selectedIds) {
                    if (_removeMode) {
                      final pl = appState.playlists.firstWhere((p) => p.id == id);
                      final idx = pl.trackPaths.indexOf(widget.track.path);
                      if (idx >= 0) {
                        await appState.removeTrackFromPlaylist(id, idx);
                      }
                    } else {
                      await appState.addTrackToPlaylist(id, widget.track);
                    }
                  }
                  if (context.mounted) Navigator.of(context).pop();
                },
          child: Text(_removeMode ? strings.remove : strings.add),
        ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final Color textColor;
  final VoidCallback onTap;

  const _ModeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : textColor.withOpacity(0.18),
            width: selected ? 1.4 : 0.8,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? accent : textColor.withOpacity(0.7)),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? accent : textColor.withOpacity(0.78),
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prompt to create a new named Queue and return its ID.
Future<String?> showCreateQueueDialog(BuildContext context) async {
  final appState = context.read<AppState>();
  final strings = AppStrings.of(appState.appLanguage);
  final nextLetter = String.fromCharCode(65 + (appState.queues.length % 26));
  final ctrl = TextEditingController(text: 'Queue $nextLetter');
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(strings.newQueue),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Queue name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
          child: Text(strings.create),
        ),
      ],
    ),
  );
  if (name == null || name.isEmpty) return null;
  await appState.createQueue(name);
  return appState.activeQueueId;
}

/// Full offline Song Info modal showing tags, audio specs, location, and play count.
Future<void> showTrackInfoSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TrackInfoSheet(track: track),
  );
}

class _TrackInfoSheet extends StatelessWidget {
  final Track track;
  const _TrackInfoSheet({required this.track});

  String _formatBytes(int bytes) {
    if (bytes <= 0) return 'Unknown';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final strings = AppStrings.of(appState.appLanguage);
    final theme = appState.themeSettings;
    final textColor = theme.textColor;
    final muted = theme.mutedTextColor;
    final playCount = appState.playCounts[track.path] ?? 0;
    final bg = theme.isLight ? Colors.white : const Color(0xFF14161A);

    final rows = <(String, String)>[
      ('File name', p.basename(track.path)),
      ('Location', track.folderPath),
      ('Title', track.title),
      ('Album', track.album.isEmpty ? '[unknown]' : track.album),
      ('Artist', track.artist.isEmpty ? '[unknown]' : track.artist),
      ('Year', track.year == null || track.year == 0 ? '[unknown]' : '${track.year}'),
      ('Duration', track.formattedDuration),
      (
        'Bitrate',
        track.bitrateKbps == null ? 'Unknown' : '${track.bitrateKbps} kbps',
      ),
      (
        'Sample rate',
        track.sampleRateHz == null ? 'Unknown' : '${track.sampleRateHz} Hz',
      ),
      ('Format', track.displayExtension),
      ('Size', _formatBytes(track.sizeBytes)),
      ('Played', '$playCount ${playCount == 1 ? 'time' : 'times'}'),
    ];

    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, ctrl) => Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
                child: Row(
                  children: [
                    TrackArtwork(songId: track.id, size: 48, borderRadius: 10),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.songInfo,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            p.basename(track.path),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: muted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: textColor.withOpacity(0.10)),
              Expanded(
                child: ListView.builder(
                  controller: ctrl,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  itemCount: rows.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rows[i].$1,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rows[i].$2,
                          style: TextStyle(color: muted, fontSize: 13),
                        ),
                      ],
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
