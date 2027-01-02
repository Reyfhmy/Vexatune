import '../models/lyric_model.dart';

/// High-precision LRC / TXT lyrics parser.
/// Supports: [mm:ss], [mm:ss.x], [mm:ss.xx], [mm:ss.xxx],
/// multi-timestamp lines, [offset:+/-ms], metadata stripping ([ti:], [ar:], [al:], [by:], etc.),
/// and plain unsynced lyrics fallback where every line is displayed at full contrast.
class LrcParser {
  static final RegExp _timestampRegex =
      RegExp(r'\[(\d{1,3}):([0-5]\d)(?:[.:](\d{1,3}))?\]');
  static final RegExp _offsetRegex =
      RegExp(r'^\[offset\s*:\s*([+-]?\d+)\s*\]$', caseSensitive: false);
  static final RegExp _metaTagRegex = RegExp(
    r'^\[(ti|ar|al|by|au|length|re|ve|id)\s*:.*\]$',
    caseSensitive: false,
  );

  static LyricsDocument parse(String raw, {String? sourcePath}) {
    if (raw.trim().isEmpty) return LyricsDocument.empty;

    final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rawLines = normalized.split('\n');

    int offsetMs = 0;
    final syncedLines = <LyricLine>[];
    final plainLines = <LyricLine>[];

    for (final line in rawLines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final offsetMatch = _offsetRegex.firstMatch(trimmed);
      if (offsetMatch != null) {
        offsetMs = int.tryParse(offsetMatch.group(1) ?? '0') ?? 0;
        continue;
      }

      if (_metaTagRegex.hasMatch(trimmed)) {
        continue;
      }

      final matches = _timestampRegex.allMatches(trimmed).toList();
      if (matches.isNotEmpty) {
        final lyricText = trimmed.replaceAll(_timestampRegex, '').trim();
        for (final m in matches) {
          final minutes = int.parse(m.group(1)!);
          final seconds = int.parse(m.group(2)!);
          final fracRaw = m.group(3);
          int ms = 0;
          if (fracRaw != null && fracRaw.isNotEmpty) {
            if (fracRaw.length == 1) {
              ms = int.parse(fracRaw) * 100;
            } else if (fracRaw.length == 2) {
              ms = int.parse(fracRaw) * 10;
            } else {
              ms = int.parse(fracRaw.substring(0, 3));
            }
          }
          final duration = Duration(
            minutes: minutes,
            seconds: seconds,
            milliseconds: ms,
          );
          syncedLines.add(LyricLine(
            timestamp: duration,
            text: lyricText.isEmpty ? '• • •' : lyricText,
          ));
        }
      } else {
        plainLines.add(LyricLine(timestamp: null, text: trimmed));
      }
    }

    if (syncedLines.isNotEmpty) {
      syncedLines.sort((a, b) => a.timestamp!.compareTo(b.timestamp!));
      return LyricsDocument(
        lines: syncedLines,
        isSynced: true,
        embeddedOffsetMs: offsetMs,
        sourcePath: sourcePath,
      );
    }

    return LyricsDocument(
      lines: plainLines,
      isSynced: false,
      embeddedOffsetMs: 0,
      sourcePath: sourcePath,
    );
  }
}
