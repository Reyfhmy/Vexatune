import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track_model.dart';
import '../services/app_state.dart';
import '../widgets/metadata_editor_sheet.dart';
import '../widgets/velour_surface.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appState = context.watch<AppState>();
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final tracks = appState.filteredTracks;
    final bottomPadding = appState.currentTrack != null ? 168.0 : 96.0;

    return CustomScrollView(
      key: const PageStorageKey<String>('library_scroll'),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const VelourLogo(size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vexatune',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          Text(
                            '${appState.allTracks.length} local tracks • 100% offline',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textColor.withOpacity(0.60),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Rescan Library',
                      onPressed: appState.isScanning ? null : appState.rescanLibrary,
                      icon: appState.isScanning
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: accent,
                              ),
                            )
                          : Icon(Icons.refresh_rounded, color: textColor),
                    ),
                    PopupMenuButton<LibrarySort>(
                      tooltip: 'Sort',
                      icon: Icon(Icons.sort_rounded, color: textColor),
                      onSelected: appState.setSort,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: LibrarySort.title,
                          child: Text('Sort by Title'),
                        ),
                        PopupMenuItem(
                          value: LibrarySort.artist,
                          child: Text('Sort by Artist'),
                        ),
                        PopupMenuItem(
                          value: LibrarySort.album,
                          child: Text('Sort by Album'),
                        ),
                        PopupMenuItem(
                          value: LibrarySort.duration,
                          child: Text('Sort by Duration'),
                        ),
                        PopupMenuItem(
                          value: LibrarySort.newest,
                          child: Text('Recently Added'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                VelourSurfaceCard(
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: appState.setSearchQuery,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Search songs, artists, or albums...',
                      hintStyle: TextStyle(color: textColor.withOpacity(0.45)),
                      icon: Icon(
                        Icons.search_rounded,
                        color: textColor.withOpacity(0.55),
                      ),
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                color: textColor.withOpacity(0.55),
                                size: 18,
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                appState.setSearchQuery('');
                              },
                            ),
                    ),
                  ),
                ),
                if (appState.allFolders.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: const Text('All Folders'),
                            selected: appState.selectedFolderFilter == null,
                            selectedColor: accent.withOpacity(0.24),
                            onSelected: (_) => appState.setFolderFilter(null),
                          ),
                        ),
                        ...appState.allFolders.map((folder) {
                          final name = folder.split('/').last;
                          final selected = appState.selectedFolderFilter == folder;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(name.isEmpty ? folder : name),
                              selected: selected,
                              selectedColor: accent.withOpacity(0.24),
                              onSelected: (_) => appState.setFolderFilter(
                                selected ? null : folder,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
                if (appState.permissionDenied)
                  VelourSurfaceCard(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.folder_off_rounded, color: accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Grant audio storage permission to automatically scan internal storage & SD card.',
                            style: TextStyle(color: textColor, fontSize: 13),
                          ),
                        ),
                        TextButton(
                          onPressed: appState.rescanLibrary,
                          child: const Text('Grant'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (tracks.isEmpty && !appState.isScanning)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.library_music_outlined,
                    size: 56,
                    color: textColor.withOpacity(0.35),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'No local audio files found',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Place music on internal storage or SD card (.mp3, .flac, .m4a, .wav, .opus, .ogg, .aac, .mka) and tap Rescan Library.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textColor.withOpacity(0.58),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: accent),
                    onPressed: appState.rescanLibrary,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Rescan Library'),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(12, 4, 12, bottomPadding),
            sliver: SliverList.builder(
              itemCount: tracks.length,
              itemBuilder: (context, index) {
                final track = tracks[index];
                final isCurrent = appState.currentTrack?.path == track.path;
                return _TrackTile(
                  key: ValueKey<String>(track.path),
                  track: track,
                  isCurrent: isCurrent,
                  onTap: () => appState.playTracks(tracks, index: index),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _TrackTile extends StatelessWidget {
  final Track track;
  final bool isCurrent;
  final VoidCallback onTap;

  const _TrackTile({
    super.key,
    required this.track,
    required this.isCurrent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final isFav =
        context.select<AppState, bool>((s) => s.favorites.contains(track.path));

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      tileColor: isCurrent ? accent.withOpacity(0.14) : Colors.transparent,
      leading: TrackArtwork(songId: track.id, size: 48, borderRadius: 12),
      title: Text(
        appState.displayTitle(track),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isCurrent ? accent : textColor,
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
          fontSize: 14.5,
        ),
      ),
      subtitle: Row(
        children: [
          if (track.qualityBadgeLabel != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.18),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                track.qualityBadgeLabel!,
                style: TextStyle(
                  color: accent,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              '${track.artist} • ${track.formattedDuration}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor.withOpacity(0.62),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            iconSize: 20,
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? accent : textColor.withOpacity(0.45),
            ),
            onPressed: () => appState.toggleFavorite(track),
          ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: textColor.withOpacity(0.55),
              size: 20,
            ),
            onSelected: (value) async {
              if (value == 'play') {
                onTap();
              } else if (value == 'next') {
                appState.playTrackNext(track);
              } else if (value == 'queue') {
                appState.addToActiveQueue(track);
              } else if (value == 'playlist') {
                _showPlaylistPicker(context, appState, track);
              } else if (value == 'fav') {
                appState.toggleFavorite(track);
              } else if (value == 'edit') {
                showMetadataEditorSheet(context, track);
              } else if (value == 'share') {
                try {
                  await Share.shareXFiles([XFile(track.path)], text: track.title);
                } catch (_) {}
              } else if (value == 'info') {
                _showTrackInfoDialog(context, track);
              } else if (value == 'hide') {
                appState.hideTrack(track);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'play',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.play_arrow_rounded, size: 20),
                  title: Text('Play Now'),
                ),
              ),
              const PopupMenuItem(
                value: 'next',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.playlist_play_rounded, size: 20),
                  title: Text('Play Next'),
                ),
              ),
              const PopupMenuItem(
                value: 'queue',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.queue_music_rounded, size: 20),
                  title: Text('Add to Active Queue'),
                ),
              ),
              const PopupMenuItem(
                value: 'playlist',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.playlist_add_rounded, size: 20),
                  title: Text('Add to Playlist…'),
                ),
              ),
              PopupMenuItem(
                value: 'fav',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 20,
                  ),
                  title: Text(isFav ? 'Remove Favorite' : 'Add to Favorites'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.edit_outlined, size: 20),
                  title: Text('Edit Metadata'),
                ),
              ),
              const PopupMenuItem(
                value: 'share',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.share_outlined, size: 20),
                  title: Text('Share Audio File'),
                ),
              ),
              const PopupMenuItem(
                value: 'info',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline_rounded, size: 20),
                  title: Text('Track Info & Path'),
                ),
              ),
              const PopupMenuItem(
                value: 'hide',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.visibility_off_outlined, size: 20),
                  title: Text('Hide from Library'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPlaylistPicker(
    BuildContext context,
    AppState appState,
    Track track,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Add to Playlist',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            if (appState.playlists.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('No playlists yet. Create one below.'),
              )
            else
              ...appState.playlists.map(
                (p) => ListTile(
                  leading: const Icon(Icons.queue_music_rounded),
                  title: Text(p.name),
                  subtitle: Text('${p.trackPaths.length} tracks'),
                  onTap: () {
                    appState.addTrackToPlaylist(p.id, track);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: const Text('New Playlist'),
              onTap: () async {
                final ctrl = TextEditingController();
                Navigator.pop(ctx);
                final name = await showDialog<String>(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    title: const Text('New Playlist'),
                    content: TextField(
                      controller: ctrl,
                      autofocus: true,
                      decoration: const InputDecoration(hintText: 'Playlist name'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dCtx),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dCtx, ctrl.text),
                        child: const Text('Create'),
                      ),
                    ],
                  ),
                );
                if (name != null && name.trim().isNotEmpty) {
                  await appState.createPlaylist(name);
                  final created = appState.playlists.last;
                  await appState.addTrackToPlaylist(created.id, track);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showTrackInfoDialog(BuildContext context, Track track) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(track.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Artist: ${track.artist}'),
            const SizedBox(height: 4),
            Text('Album: ${track.album}'),
            const SizedBox(height: 4),
            Text('Duration: ${track.formattedDuration}'),
            const SizedBox(height: 4),
            Text('Format: ${track.formatDetails}'),
            const SizedBox(height: 8),
            Text(
              track.path,
              style: const TextStyle(fontSize: 11.5, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
