class LyricLine {
  final Duration? timestamp;
  final String text;

  const LyricLine({
    this.timestamp,
    required this.text,
  });

  bool get isSynced => timestamp != null;
}

class LyricsDocument {
  final List<LyricLine> lines;
  final bool isSynced;
  final int embeddedOffsetMs;
  final String? sourcePath;

  const LyricsDocument({
    required this.lines,
    required this.isSynced,
    this.embeddedOffsetMs = 0,
    this.sourcePath,
  });

  static const empty = LyricsDocument(lines: [], isSynced: false);

  bool get isEmpty => lines.isEmpty;

  /// Returns active line index for a given playback position + user offset.
  int activeIndexFor(Duration position, {int manualOffsetMs = 0}) {
    if (!isSynced || lines.isEmpty) return -1;
    final adjustedMs =
        position.inMilliseconds + embeddedOffsetMs + manualOffsetMs;
    int active = -1;
    for (int i = 0; i < lines.length; i++) {
      final ts = lines[i].timestamp;
      if (ts == null) continue;
      if (ts.inMilliseconds <= adjustedMs) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }
}
