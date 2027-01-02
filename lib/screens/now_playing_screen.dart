import 'dart:ui';
import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../models/track_model.dart';
import '../services/app_state.dart';
import '../services/audio_handler.dart';
import '../widgets/lyrics_editor_sheet.dart';
import '../widgets/metadata_editor_sheet.dart';
import '../widgets/vexatune_surface.dart';
import '../widgets/waveform_visualizer.dart';
import 'equalizer_screen.dart';

/// Full-screen Now Playing modal:
/// - Swipe down to minimize
/// - Swipe left/right PageView between Player ↔ Lyrics ↔ Queue
/// - Zero gesture conflict with seek bars or inner scrollables
class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  final PageController _pageController = PageController(initialPage: 0);
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final track = appState.currentTrack;
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;

    return AmbientOrbBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // Top drag handle + tab indicator + close (swipe down here to minimize)
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) > 260) {
                    Navigator.of(context).pop();
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: textColor,
                          size: 30,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: ['Player', 'Lyrics', 'Queue', 'EQ']
                              .asMap()
                              .entries
                              .map((entry) {
                            final active = _pageIndex == entry.key;
                            return GestureDetector(
                              onTap: () => _pageController.animateToPage(
                                entry.key,
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  entry.value,
                                  style: TextStyle(
                                    color: active
                                        ? accent
                                        : textColor.withOpacity(0.55),
                                    fontWeight: active
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.edit_outlined,
                          color: textColor.withOpacity(0.8),
                          size: 21,
                        ),
                        tooltip: 'Edit Metadata',
                        onPressed: track == null
                            ? null
                            : () => showMetadataEditorSheet(context, track),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                  child: track == null
                      ? Center(
                          child: Text(
                            'Nothing playing yet.',
                            style: TextStyle(color: textColor.withOpacity(0.6)),
                          ),
                        )
                      : PageView(
                          controller: _pageController,
                          onPageChanged: (i) => setState(() => _pageIndex = i),
                          children: [
                            _PlayerTab(
                              track: track,
                              onOpenLyrics: () => _pageController.animateToPage(
                                1,
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                            const _LyricsTab(),
                            const _QueueTab(),
                            const EqualizerScreen(
                              key: PageStorageKey('np_tab_equalizer'),
                              embedded: true,
                            ),
                          ],
                        ),
                ),
              ],
            ),
        ),
      ),
    );
  }
}

class _PlayerTab extends StatelessWidget {
  final Track track;
  final VoidCallback onOpenLyrics;
  const _PlayerTab({required this.track, required this.onOpenLyrics});

  void _showAlbumTapDialog(BuildContext context, AppState appState) {
    final options = [
      (0, 'Do nothing'),
      (1, 'Show lyrics'),
      (2, 'View album art'),
      (3, 'Play or Pause'),
    ];
    showDialog(
      context: context,
      builder: (ctx) => Consumer<AppState>(
        builder: (_, state, __) => AlertDialog(
          title: const Text('When I tap on Album Art...'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((opt) {
              return RadioListTile<int>(
                value: opt.$1,
                groupValue: state.albumArtTapAction,
                title: Text(opt.$2),
                contentPadding: EdgeInsets.zero,
                onChanged: (v) {
                  if (v != null) state.setAlbumArtTapAction(v);
                  Navigator.pop(ctx);
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () {
                state.setAlbumArtTapAction(1);
                Navigator.pop(ctx);
              },
              child: const Text('RESET'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('CANCEL'),
            ),
          ],
        ),
      ),
    );
  }

  void _openFullArtViewer(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: InteractiveViewer(
              maxScale: 4.0,
              child: TrackArtwork(
                songId: track.id,
                size: MediaQuery.of(ctx).size.width * 0.92,
                borderRadius: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showSpeedDialog(BuildContext context, AppState appState) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Playback Speed & Pitch',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                TextButton(
                  onPressed: appState.audioHandler.resetSpeedAndPitch,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StreamBuilder<double>(
              stream: appState.audioHandler.speedStream,
              initialData: appState.audioHandler.currentSpeed,
              builder: (_, snap) {
                final speed = snap.data ?? 1.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Speed',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          '${speed.toStringAsFixed(2)}x',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    Slider(
                      min: 0.5,
                      max: 2.0,
                      divisions: 30,
                      value: speed.clamp(0.5, 2.0),
                      onChanged: appState.audioHandler.setPlaybackSpeed,
                    ),
                  ],
                );
              },
            ),
            StreamBuilder<double>(
              stream: appState.audioHandler.pitchStream,
              initialData: appState.audioHandler.currentPitch,
              builder: (_, snap) {
                final pitch = snap.data ?? 1.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pitch',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          '${pitch.toStringAsFixed(2)}x',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    Slider(
                      min: 0.5,
                      max: 2.0,
                      divisions: 30,
                      value: pitch.clamp(0.5, 2.0),
                      onChanged: appState.audioHandler.setPlaybackPitch,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSleepTimerSheet(BuildContext context, AppState appState) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Sleep Timer',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            ...SleepTimerOption.values.map(
              (option) => ListTile(
                title: Text(option.label),
                trailing: appState.audioHandler.sleepOption == option
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () {
                  appState.audioHandler.setSleepTimer(option);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final handler = appState.audioHandler;
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final isFav = appState.isFavorite(track);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
      child: Column(
        children: [
          // Album art (tap = customizable action, long-press = Musicolet-style action menu)
          GestureDetector(
            onTap: () {
              switch (appState.albumArtTapAction) {
                case 1:
                  onOpenLyrics();
                  break;
                case 2:
                  _openFullArtViewer(context);
                  break;
                case 3:
                  if (appState.isPlaying) {
                    handler.pause();
                  } else {
                    handler.play();
                  }
                  break;
                default:
                  break;
              }
            },
            onLongPress: () => _showAlbumTapDialog(context, appState),
            child: VexatuneSurfaceCard(
              borderRadius: 28,
              padding: const EdgeInsets.all(6),
              child: TrackArtwork(
                songId: track.id,
                size: MediaQuery.of(context).size.width * 0.72,
                borderRadius: 24,
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Lossless / Hi-Res badge + format details
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (track.qualityBadgeLabel != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: accent.withOpacity(0.5)),
                  ),
                  child: Text(
                    track.qualityBadgeLabel!,
                    style: TextStyle(
                      color: accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                track.formatDetails,
                style: TextStyle(
                  color: textColor.withOpacity(0.62),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Track info + Favorite
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appState.displayTitle(track),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${track.artist} • ${track.album}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor.withOpacity(0.68),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? accent : textColor.withOpacity(0.68),
                  size: 28,
                ),
                onPressed: () => appState.toggleFavorite(track),
              ),
            ],
          ),

          if (appState.showVisualizer) ...[
            const SizedBox(height: 10),
            StreamBuilder<int?>(
              stream: handler.androidAudioSessionIdStream,
              initialData: handler.androidAudioSessionId,
              builder: (_, sessionSnap) => WaveformVisualizer(
                isPlaying: appState.isPlaying,
                audioSessionId: sessionSnap.data,
                color: accent,
                height: 32,
              ),
            ),
          ],

          const SizedBox(height: 8),

          // High-frequency interactive seek bar
          StreamBuilder<Duration>(
            stream: handler.highFrequencyPositionStream,
            initialData: handler.position,
            builder: (context, snap) {
              final pos = snap.data ?? Duration.zero;
              final dur = handler.duration ?? track.duration;
              final maxMs = dur.inMilliseconds > 0
                  ? dur.inMilliseconds.toDouble()
                  : 1.0;
              final valMs = pos.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();

              return Column(
                children: [
                  Slider(
                    min: 0.0,
                    max: maxMs,
                    value: valMs,
                    onChanged: (v) =>
                        handler.seek(Duration(milliseconds: v.round())),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          Track.formatDuration(pos),
                          style: TextStyle(
                            color: textColor.withOpacity(0.66),
                            fontSize: 11.5,
                          ),
                        ),
                        if (handler.loopA != null || handler.loopB != null)
                          Text(
                            'A–B: ${Track.formatDuration(handler.loopA ?? Duration.zero)} → ${handler.loopB != null ? Track.formatDuration(handler.loopB!) : '…'}',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        Text(
                          Track.formatDuration(dur),
                          style: TextStyle(
                            color: textColor.withOpacity(0.66),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 12),

          // Transport controls: Shuffle, Prev, -10s, Play/Pause, +10s, Next, Repeat
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'Rewind ${appState.seekStepSec}s',
                icon: Icon(
                  appState.seekStepSec == 5
                      ? Icons.replay_5_rounded
                      : appState.seekStepSec == 30
                          ? Icons.replay_30_rounded
                          : Icons.replay_10_rounded,
                  color: textColor.withOpacity(0.84),
                  size: 26,
                ),
                onPressed: handler.rewindBackward10,
              ),
              IconButton(
                icon: Icon(
                  Icons.skip_previous_rounded,
                  color: textColor,
                  size: 36,
                ),
                onPressed: handler.skipToPrevious,
              ),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(0.45),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: IconButton(
                  iconSize: 36,
                  color: accent.computeLuminance() > 0.5
                      ? Colors.black
                      : Colors.white,
                  icon: Icon(
                    appState.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  onPressed: () {
                    if (appState.isPlaying) {
                      handler.pause();
                    } else {
                      handler.play();
                    }
                  },
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.skip_next_rounded,
                  color: textColor,
                  size: 36,
                ),
                onPressed: handler.skipToNext,
              ),
              IconButton(
                tooltip: 'Forward ${appState.seekStepSec}s',
                icon: Icon(
                  appState.seekStepSec == 5
                      ? Icons.forward_5_rounded
                      : appState.seekStepSec == 30
                          ? Icons.forward_30_rounded
                          : Icons.forward_10_rounded,
                  color: textColor.withOpacity(0.84),
                  size: 26,
                ),
                onPressed: handler.skipForward10,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Secondary power controls bar
          VexatuneSurfaceCard(
            borderRadius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                StreamBuilder<bool>(
                  stream: handler.shuffleModeEnabledStream,
                  initialData: false,
                  builder: (_, snap) {
                    final on = snap.data ?? false;
                    return IconButton(
                      tooltip: 'Shuffle',
                      icon: Icon(
                        Icons.shuffle_rounded,
                        color: on ? accent : textColor.withOpacity(0.6),
                      ),
                      onPressed: () => handler.setShuffleEnabled(!on),
                    );
                  },
                ),
                StreamBuilder<LoopMode>(
                  stream: handler.loopModeStream,
                  initialData: LoopMode.off,
                  builder: (_, snap) {
                    final mode = snap.data ?? LoopMode.off;
                    IconData icon = Icons.repeat_rounded;
                    if (mode == LoopMode.one) icon = Icons.repeat_one_rounded;
                    return IconButton(
                      tooltip: 'Repeat',
                      icon: Icon(
                        icon,
                        color: mode == LoopMode.off
                            ? textColor.withOpacity(0.6)
                            : accent,
                      ),
                      onPressed: () {
                        final next = mode == LoopMode.off
                            ? LoopMode.all
                            : mode == LoopMode.all
                                ? LoopMode.one
                                : LoopMode.off;
                        handler.setRepeatLoopMode(next);
                      },
                    );
                  },
                ),
                TextButton(
                  onPressed: () {
                    if (handler.loopA == null) {
                      handler.setLoopA(handler.position);
                    } else if (handler.loopB == null) {
                      handler.setLoopB(handler.position);
                    } else {
                      handler.clearAbLoop();
                    }
                  },
                  child: Text(
                    handler.loopA == null
                        ? 'A–B'
                        : handler.loopB == null
                            ? 'Set B'
                            : 'Clear',
                    style: TextStyle(
                      color: handler.loopA != null
                          ? accent
                          : textColor.withOpacity(0.76),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Speed & Pitch',
                  icon: Icon(
                    Icons.speed_rounded,
                    color: textColor.withOpacity(0.78),
                  ),
                  onPressed: () => _showSpeedDialog(context, appState),
                ),
                IconButton(
                  tooltip: 'Sleep Timer',
                  icon: Icon(
                    Icons.bedtime_outlined,
                    color: handler.sleepOption != SleepTimerOption.off
                        ? accent
                        : textColor.withOpacity(0.78),
                  ),
                  onPressed: () => _showSleepTimerSheet(context, appState),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LyricsTab extends StatefulWidget {
  const _LyricsTab();

  @override
  State<_LyricsTab> createState() => _LyricsTabState();
}

class _LyricsTabState extends State<_LyricsTab> {
  final ScrollController _scrollController = ScrollController();
  List<GlobalKey> _lineKeys = [];
  String? _lastDocSignature;
  bool _userScrolling = false;
  Timer? _resumeAutoScrollTimer;
  int _lastActiveIndex = -1;

  void _ensureLineKeys(String signature, int count) {
    if (_lastDocSignature != signature || _lineKeys.length != count) {
      _lastDocSignature = signature;
      _lineKeys = List.generate(count, (_) => GlobalKey());
      _lastActiveIndex = -1;
    }
  }

  void _scrollToActiveLine(int activeIdx) {
    if (activeIdx < 0 || activeIdx >= _lineKeys.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _userScrolling || activeIdx >= _lineKeys.length) return;
      final ctx = _lineKeys[activeIdx].currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _resumeAutoScrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onUserScroll() {
    _userScrolling = true;
    _resumeAutoScrollTimer?.cancel();
    _resumeAutoScrollTimer = Timer(const Duration(seconds: 3), () {
      _userScrolling = false;
    });
  }

  Future<void> _importLrc(AppState appState) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['lrc', 'txt'],
    );
    if (result?.files.single.path != null) {
      await appState.importLrcFileForCurrent(result!.files.single.path!);
    }
  }

  Future<void> _editLyrics(BuildContext context, AppState appState) async {
    final track = appState.currentTrack;
    if (track == null) return;
    await showLyricsEditorScreen(context, track);
  }

  void _showLyricsStudioSheet(BuildContext context, AppState appState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer<AppState>(
        builder: (_, state, __) {
          final accent = state.effectiveAccent;
          final tc = state.themeSettings.textColor;
          final offsetMs = state.currentLyricOffsetMs;

          Widget segBtn(String label, bool selected, VoidCallback onTap) {
            return Expanded(
              child: GestureDetector(
                onTap: onTap,
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? accent.withOpacity(0.18) : Colors.transparent,
                    border: Border.all(
                      color: selected ? accent : tc.withOpacity(0.22),
                      width: selected ? 1.5 : 1.0,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected ? accent : tc,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Lyrics Studio',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Actions: Edit/Sync & Import
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _editLyrics(context, state);
                          },
                          icon: const Icon(Icons.edit_note_rounded, size: 20),
                          label: const Text('Edit / Sync'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _importLrc(state);
                          },
                          icon: const Icon(Icons.file_open_outlined, size: 18),
                          label: const Text('Import .lrc'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Sync Offset
                  Text(
                    'Sync Offset (${offsetMs >= 0 ? '+' : ''}${(offsetMs / 1000).toStringAsFixed(1)}s)',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      segBtn('-0.5s', false, () => state.adjustLyricOffset(-500)),
                      segBtn('-0.1s', false, () => state.adjustLyricOffset(-100)),
                      segBtn('Reset', offsetMs == 0, state.resetLyricOffset),
                      segBtn('+0.1s', false, () => state.adjustLyricOffset(100)),
                      segBtn('+0.5s', false, () => state.adjustLyricOffset(500)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Echo Music-style Animation Style
                  const Text(
                    'Animation Style',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      segBtn('Classic', state.lyricAnimStyle == 0, () => state.setLyricAnimStyle(0)),
                      segBtn('Fade', state.lyricAnimStyle == 1, () => state.setLyricAnimStyle(1)),
                      segBtn('Blur', state.lyricAnimStyle == 2, () => state.setLyricAnimStyle(2)),
                      segBtn('Pop', state.lyricAnimStyle == 3, () => state.setLyricAnimStyle(3)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Text Size: S / M / L / XL
                  const Text(
                    'Text Size',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      segBtn('S', state.lyricFontSize == 0, () => state.setLyricFontSize(0)),
                      segBtn('M', state.lyricFontSize == 1, () => state.setLyricFontSize(1)),
                      segBtn('L', state.lyricFontSize == 2, () => state.setLyricFontSize(2)),
                      segBtn('XL', state.lyricFontSize == 3, () => state.setLyricFontSize(3)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Alignment & Font
                  Row(
                    children: [
                      segBtn('Left', state.lyricAlign == 0, () => state.setLyricAlign(0)),
                      segBtn('Center', state.lyricAlign == 1, () => state.setLyricAlign(1)),
                      segBtn('Right', state.lyricAlign == 2, () => state.setLyricAlign(2)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      segBtn('Sans', !state.lyricSerif, () => state.setLyricSerif(false)),
                      segBtn('Serif', state.lyricSerif, () => state.setLyricSerif(true)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Line Spacing
                  const Text(
                    'Line Spacing',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      segBtn('Compact', state.lyricLineSpacing == 0, () => state.setLyricLineSpacing(0)),
                      segBtn('Normal', state.lyricLineSpacing == 1, () => state.setLyricLineSpacing(1)),
                      segBtn('Relaxed', state.lyricLineSpacing == 2, () => state.setLyricLineSpacing(2)),
                    ],
                  ),
                  const SizedBox(height: 10),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Show mm:ss.xx timestamps',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    value: state.showLyricTimestamps,
                    activeColor: accent,
                    onChanged: state.setShowLyricTimestamps,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final doc = appState.currentLyrics;
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final offsetMs = appState.currentLyricOffsetMs;
    final animStyle = appState.lyricAnimStyle;
    final vertPad = appState.lyricLineSpacing == 0
        ? 7.0
        : (appState.lyricLineSpacing == 2 ? 17.0 : 11.5);
    final baseFontSize = switch (appState.lyricFontSize) {
      0 => 15.0,
      2 => 22.0,
      3 => 26.0,
      _ => 18.5,
    };

    return Stack(
      children: [
        doc.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lyrics_outlined,
                        size: 52,
                        color: textColor.withOpacity(0.32),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No lyrics found',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tap the button below to import .lrc/.txt or paste lyrics manually.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor.withOpacity(0.56),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.tonalIcon(
                        onPressed: () => _editLyrics(context, appState),
                        icon: const Icon(Icons.edit_note_rounded, size: 20),
                        label: const Text('Add / Edit Lyrics'),
                      ),
                    ],
                  ),
                ),
              )
            : StreamBuilder<Duration>(
                stream: appState.audioHandler.highFrequencyPositionStream,
                builder: (context, snap) {
                  final pos = snap.data ?? appState.audioHandler.position;
                  final activeIdx = doc.activeIndexFor(
                    pos,
                    manualOffsetMs: offsetMs,
                  );

                  final docSig = '${appState.currentTrack?.path ?? ''}:${doc.lines.length}:${doc.isSynced}';
                  _ensureLineKeys(docSig, doc.lines.length);

                  if (doc.isSynced &&
                      activeIdx >= 0 &&
                      activeIdx != _lastActiveIndex &&
                      !_userScrolling) {
                    _lastActiveIndex = activeIdx;
                    _scrollToActiveLine(activeIdx);
                  }

                  return NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n is UserScrollNotification) _onUserScroll();
                      return false;
                    },
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(22, 48, 22, 160),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: List.generate(doc.lines.length, (idx) {
                        final line = doc.lines[idx];
                        final isActive = doc.isSynced && idx == activeIdx;
                        final dist = activeIdx < 0 ? 0 : (idx - activeIdx).abs();

                        // Plain unsynced lyrics rule: ALL lines full readable contrast.
                        double opacity = 1.0;
                        if (doc.isSynced && !isActive) {
                          if (animStyle == 1 || animStyle == 2) {
                            opacity = (0.52 - (dist - 1) * 0.12).clamp(0.18, 0.52);
                          } else {
                            opacity = 0.45;
                          }
                        }

                        final color = !doc.isSynced
                            ? textColor
                            : (isActive ? accent : textColor.withOpacity(opacity));

                        final align = appState.lyricAlign == 0
                            ? TextAlign.left
                            : (appState.lyricAlign == 2
                                ? TextAlign.right
                                : TextAlign.center);

                        Widget textWidget = AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          style: TextStyle(
                            color: color,
                            fontFamily: appState.lyricSerif ? 'serif' : null,
                            fontSize: isActive ? baseFontSize + 3.5 : baseFontSize,
                            fontWeight: isActive || !doc.isSynced
                                ? FontWeight.w800
                                : FontWeight.w500,
                            height: 1.36,
                          ),
                          child: (doc.isSynced &&
                                  appState.showLyricTimestamps &&
                                  line.timestamp != null)
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? accent.withOpacity(0.22)
                                            : textColor.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        formatLrcTimestamp(line.timestamp!),
                                        style: TextStyle(
                                          color: isActive
                                              ? accent
                                              : textColor.withOpacity(0.55),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(line.text, textAlign: align),
                                    ),
                                  ],
                                )
                              : Text(line.text, textAlign: align),
                        );

                        // Apple / Echo Music-style Blur Focus
                        if (doc.isSynced && animStyle == 2 && !isActive && dist > 0) {
                          final sigma = (dist * 0.85).clamp(0.8, 2.8);
                          textWidget = ImageFiltered(
                            imageFilter: ImageFilter.blur(
                              sigmaX: sigma,
                              sigmaY: sigma,
                            ),
                            child: textWidget,
                          );
                        }

                        // Scale Pop effect
                        if (doc.isSynced && animStyle == 3) {
                          textWidget = AnimatedScale(
                            duration: const Duration(milliseconds: 220),
                            scale: isActive ? 1.05 : 0.96,
                            alignment: appState.lyricAlign == 0
                                ? Alignment.centerLeft
                                : (appState.lyricAlign == 2
                                    ? Alignment.centerRight
                                    : Alignment.center),
                            child: textWidget,
                          );
                        }

                        return GestureDetector(
                          key: _lineKeys[idx],
                          onTap: () {
                            if (line.timestamp != null) {
                              final seekMs = (line.timestamp!.inMilliseconds -
                                      doc.embeddedOffsetMs -
                                      offsetMs)
                                  .clamp(0, 86400000);
                              appState.audioHandler.seek(
                                Duration(milliseconds: seekMs),
                              );
                            }
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: vertPad),
                            child: textWidget,
                          ),
                        );
                        }),
                      ),
                    ),
                  );
                },
              ),

        // Clean single floating Lyrics Studio button (bottom-right)
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.small(
            heroTag: 'lyrics_studio_fab',
            backgroundColor: accent.withOpacity(0.22),
            foregroundColor: accent,
            elevation: 0,
            tooltip: 'Lyrics Studio',
            onPressed: () => _showLyricsStudioSheet(context, appState),
            child: const Icon(Icons.tune_rounded, size: 20),
          ),
        ),
      ],
    );
  }
}

class _QueueTab extends StatelessWidget {
  const _QueueTab();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final queue = appState.activeQueue;
    final tracks = appState.resolveTracksByPaths(queue.trackPaths);
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Text(
            '${queue.name} • ${tracks.length} tracks',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
        Expanded(
          child: tracks.isEmpty
              ? Center(
                  child: Text(
                    'Active queue is empty.',
                    style: TextStyle(color: textColor.withOpacity(0.55)),
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.only(bottom: 32),
                  itemCount: tracks.length,
                  onReorder: appState.reorderActiveQueue,
                  itemBuilder: (context, idx) {
                    final t = tracks[idx];
                    final isCurrent = appState.currentTrack?.path == t.path;
                    return ListTile(
                      key: ValueKey('active_q_${t.path}_$idx'),
                      onTap: () => appState.audioHandler.skipToQueueItem(idx),
                      leading: TrackArtwork(songId: t.id, size: 42),
                      title: Text(
                        t.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent ? accent : textColor,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        '${t.artist} • ${t.formattedDuration}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor.withOpacity(0.58),
                          fontSize: 12,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: textColor.withOpacity(0.55),
                            ),
                            onPressed: () => appState.removeActiveQueueItem(idx),
                          ),
                          Icon(
                            Icons.drag_handle_rounded,
                            color: textColor.withOpacity(0.42),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
