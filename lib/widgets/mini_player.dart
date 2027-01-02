import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track_model.dart';
import '../services/app_state.dart';
import 'vexatune_surface.dart';

/// Persistent minimized player sitting cleanly above the Bottom Navigation Bar.
class MiniPlayer extends StatelessWidget {
  final VoidCallback onExpand;

  const MiniPlayer({super.key, required this.onExpand});

  @override
  Widget build(BuildContext context) {
    return Selector<AppState, (Track?, bool, Color)>(
      selector: (_, s) => (s.currentTrack, s.isPlaying, s.effectiveAccent),
      builder: (context, data, _) {
        final track = data.$1;
        if (track == null) return const SizedBox.shrink();

        final isPlaying = data.$2;
        final accent = data.$3;
        final appState = context.read<AppState>();
        final textColor = appState.themeSettings.textColor;

        return GestureDetector(
          onTap: onExpand,
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) < -180) {
              onExpand();
            }
          },
          child: VexatuneSurfaceCard(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            borderRadius: 18,
            blurSigma: 22,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                  child: Row(
                    children: [
                      TrackArtwork(songId: track.id, size: 44, borderRadius: 10),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              appState.displayTitle(track),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (track.qualityBadgeLabel != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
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
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    track.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: textColor.withOpacity(0.66),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: textColor,
                          size: 28,
                        ),
                        onPressed: () {
                          if (isPlaying) {
                            appState.audioHandler.pause();
                          } else {
                            appState.audioHandler.play();
                          }
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.skip_next_rounded,
                          color: textColor,
                          size: 26,
                        ),
                        onPressed: appState.audioHandler.skipToNext,
                      ),
                    ],
                  ),
                ),
                // Thin live progress indicator
                StreamBuilder<Duration>(
                  stream: appState.audioHandler.highFrequencyPositionStream,
                  builder: (context, snapshot) {
                    final pos = snapshot.data ?? Duration.zero;
                    final total = track.duration.inMilliseconds;
                    final progress = total > 0
                        ? (pos.inMilliseconds / total).clamp(0.0, 1.0)
                        : 0.0;
                    return LinearProgressIndicator(
                      value: progress,
                      minHeight: 2.5,
                      backgroundColor: textColor.withOpacity(0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
