import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_strings.dart';
import '../models/track_model.dart';
import '../services/app_state.dart';
import '../widgets/track_actions_sheet.dart';
import '../widgets/vexatune_surface.dart';

/// True Queue tab (defaults to customizable "Queue A"):
/// - Empty state when no songs have been added to the active queue
/// - Switch between queues, create new queue, rename active queue, clear queue
/// - Reorderable tracks, shuffle, total duration, and locked search bar
class QueueScreen extends StatefulWidget {
  final VoidCallback? onBrowseExplore;

  const QueueScreen({super.key, this.onBrowseExplore});

  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatTotalDuration(List<Track> tracks) {
    var totalSeconds = 0;
    for (final t in tracks) {
      totalSeconds += t.duration.inSeconds;
    }
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final secStr = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:$secStr';
    }
    return '$minutes:$secStr';
  }

  Future<void> _renameCurrentQueue(BuildContext context, AppState appState) async {
    final strings = AppStrings.of(appState.appLanguage);
    final active = appState.activeQueue;
    final ctrl = TextEditingController(text: active.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.renameQueue),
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
            child: Text(strings.save),
          ),
        ],
      ),
    );
    if (newName != null && newName.isNotEmpty) {
      await appState.renameQueue(active.id, newName);
    }
  }

  void _showQueueSwitcher(BuildContext context, AppState appState) {
    final strings = AppStrings.of(appState.appLanguage);
    final accent = appState.effectiveAccent;
    final textColor = appState.themeSettings.textColor;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: appState.themeSettings.isLight
          ? Colors.white
          : const Color(0xFF1A1D21),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.queuesTitle,
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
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
                  title: Text(
                    '${entry.key + 1}. ${q.name}',
                    style: TextStyle(
                      color: isActive ? accent : textColor,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    '${q.trackPaths.length} tracks',
                    style: TextStyle(color: textColor.withOpacity(0.55)),
                  ),
                  trailing: appState.queues.length > 1
                      ? IconButton(
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: textColor.withOpacity(0.5),
                            size: 20,
                          ),
                          onPressed: () {
                            appState.deleteQueue(q.id);
                            Navigator.of(ctx).pop();
                          },
                        )
                      : null,
                  onTap: () {
                    appState.switchQueue(q.id);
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
                onTap: () {
                  Navigator.of(ctx).pop();
                  showCreateQueueDialog(context);
                },
              ),
            ],
          ),
        ),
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

    final activeQueue = appState.activeQueue;
    final queueTracks = appState.resolveTracksByPaths(activeQueue.trackPaths);

    final q = _query.trim().toLowerCase();
    final visible = q.isEmpty
        ? queueTracks
        : queueTracks
            .where(
              (t) =>
                  t.title.toLowerCase().contains(q) ||
                  t.artist.toLowerCase().contains(q) ||
                  t.album.toLowerCase().contains(q),
            )
            .toList();

    return Column(
      children: [
        // Top header: Active queue dropdown + actions
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 6),
          child: Row(
            children: [
              const VexatuneLogo(size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _showQueueSwitcher(context, appState),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                activeQueue.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: textColor.withOpacity(0.7),
                              size: 20,
                            ),
                          ],
                        ),
                        Text(
                          '${queueTracks.length} songs - ${_formatTotalDuration(queueTracks)}',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: strings.shuffle,
                onPressed: queueTracks.isEmpty
                    ? null
                    : () {
                        final shuffled = List<Track>.from(queueTracks)
                          ..shuffle();
                        appState.playTracks(shuffled, index: 0);
                      },
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: queueTracks.isEmpty
                      ? textColor.withOpacity(0.28)
                      : textColor,
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: textColor),
                onSelected: (value) {
                  if (value == 'rename') {
                    _renameCurrentQueue(context, appState);
                  } else if (value == 'new') {
                    showCreateQueueDialog(context);
                  } else if (value == 'clear') {
                    appState.clearActiveQueue();
                  } else if (value == 'delete' && appState.queues.length > 1) {
                    appState.deleteQueue(activeQueue.id);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'new',
                    child: Text(strings.newQueue),
                  ),
                  PopupMenuItem(
                    value: 'rename',
                    child: Text(strings.renameQueue),
                  ),
                  if (queueTracks.isNotEmpty)
                    PopupMenuItem(
                      value: 'clear',
                      child: Text(strings.clearQueue),
                    ),
                  if (appState.queues.length > 1)
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(strings.deleteQueue),
                    ),
                ],
              ),
            ],
          ),
        ),

        // Locked search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: VexatuneSurfaceCard(
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(color: textColor, fontSize: 14),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: strings.searchInQueue,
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
        ),

        // Queue list or empty state
        Expanded(
          child: queueTracks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.queue_music_rounded,
                          size: 56,
                          color: textColor.withOpacity(0.30),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          strings.queueEmptyTitle,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          strings.queueEmptySubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: muted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (widget.onBrowseExplore != null)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent,
                                ),
                                onPressed: widget.onBrowseExplore,
                                icon: const Icon(Icons.explore_rounded),
                                label: Text(strings.browseSongs),
                              ),
                            OutlinedButton.icon(
                              onPressed: () => showCreateQueueDialog(context),
                              icon: const Icon(Icons.add_rounded),
                              label: Text(strings.newQueue),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : q.isNotEmpty
                  ? ListView.builder(
                      padding: EdgeInsets.fromLTRB(12, 4, 12, bottomPadding),
                      itemCount: visible.length,
                      itemBuilder: (ctx, index) {
                        final track = visible[index];
                        final isCurrent =
                            appState.currentTrack?.path == track.path;
                        return _QueueTrackTile(
                          key: ValueKey('q_search_${track.path}_$index'),
                          track: track,
                          isCurrent: isCurrent,
                          textColor: textColor,
                          muted: muted,
                          accent: accent,
                          onTap: () =>
                              appState.playTracks(visible, index: index),
                          onMore: () => showTrackActionsSheet(context, track),
                        );
                      },
                    )
                  : ReorderableListView.builder(
                      padding: EdgeInsets.fromLTRB(12, 4, 12, bottomPadding),
                      itemCount: queueTracks.length,
                      onReorder: appState.reorderActiveQueue,
                      itemBuilder: (ctx, index) {
                        final track = queueTracks[index];
                        final isCurrent =
                            appState.currentTrack?.path == track.path;
                        return _QueueTrackTile(
                          key: ValueKey('q_${track.path}_$index'),
                          track: track,
                          isCurrent: isCurrent,
                          textColor: textColor,
                          muted: muted,
                          accent: accent,
                          onTap: () =>
                              appState.playTracks(queueTracks, index: index),
                          onMore: () => showTrackActionsSheet(context, track),
                          onRemove: () => appState.removeActiveQueueItem(index),
                          showDragHandle: true,
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _QueueTrackTile extends StatelessWidget {
  final Track track;
  final bool isCurrent;
  final Color textColor;
  final Color muted;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onMore;
  final VoidCallback? onRemove;
  final bool showDragHandle;

  const _QueueTrackTile({
    super.key,
    required this.track,
    required this.isCurrent,
    required this.textColor,
    required this.muted,
    required this.accent,
    required this.onTap,
    required this.onMore,
    this.onRemove,
    this.showDragHandle = false,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      tileColor: isCurrent ? accent.withOpacity(0.14) : Colors.transparent,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDragHandle)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Icon(
                Icons.drag_handle_rounded,
                color: isCurrent ? accent : textColor.withOpacity(0.42),
                size: 20,
              ),
            ),
          TrackArtwork(songId: track.id, size: 46, borderRadius: 10),
        ],
      ),
      title: Text(
        appState.displayTitle(track),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isCurrent ? accent : textColor,
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        track.album.isNotEmpty
            ? '${track.artist} - ${track.album}'
            : track.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: muted, fontSize: 11.8),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            track.formattedDuration,
            style: TextStyle(color: muted, fontSize: 11.5),
          ),
          if (onRemove != null)
            IconButton(
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.close_rounded,
                color: textColor.withOpacity(0.45),
              ),
              onPressed: onRemove,
            ),
          IconButton(
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.more_horiz_rounded,
              color: textColor.withOpacity(0.65),
            ),
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}
